#!/usr/bin/env python3
"""Generate the deterministic synthetic corpora for OmAI Engine SYN-01.

Phase 0 constraint: Python standard library only. No network, no user data,
no third-party packages. All randomness comes from the explicit xorshift64*
PRNG below, so output is byte-for-byte reproducible across Python versions.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
from pathlib import Path

GENERATOR_VERSION = "make_corpora.v1"
SEED = 0x4F4D414953594E01
MASK64 = (1 << 64) - 1

GRAMMAR_TARGET_BYTES = 200_000
MARKOV_SYMBOLS = 32_768
DOCS_RECORDS = 128

DETERMINERS = ("the", "a", "each", "every", "some", "no")
ADJECTIVES = (
    "small", "local", "deterministic", "quiet", "binary",
    "synthetic", "portable", "compact",
)
NOUNS = (
    "model", "corpus", "token", "dataset", "engine", "checkpoint",
    "grammar", "sample", "byte", "stream",
)
VERBS = (
    "reads", "writes", "splits", "hashes", "validates",
    "generates", "encodes", "evaluates",
)
ADVERBS = ("quickly", "locally", "exactly", "twice", "offline", "deterministically")
PREPOSITIONS = ("from", "into", "with", "without", "before", "after")
CONJUNCTIONS = ("and", "or", "but")
PUNCTUATION = (".", ".", ".", "?", "!")

# First-order chain over byte values 0x61 ('a') and 0x62 ('b').
# Weights are integers out of 10: a->a=9/10, a->b=1/10,
# b->a=2/10, b->b=8/10. The initial emitted symbol is 'a'.
MARKOV_ALPHABET = ("a", "b")
MARKOV_WEIGHTS = {"a": (9, 1), "b": (2, 8)}
MARKOV_DENOMINATOR = 10

EDGE_FILES: dict[str, bytes] = {
    "invalid_utf8.bin": b"ascii line\n\xff\xfe\x80\nsecond\n",
    "bom.txt": b"\xef\xbb\xbfBOM line one\nline two\n",
    "crlf.txt": b"alpha\r\nbeta\r\ngamma\r\n",
    "empty.txt": b"",
    "empty_lines.txt": b"first\n\n\nlast\n",
    "spaces.txt": b"  leading\ntrailing  \n   \ninner   space\n",
    "duplicates.txt": b"alpha\nbeta\nalpha\nbeta\nalpha\n",
    "missing_field.jsonl": (
        b'{"doc_id":"ok-1","schema_version":"docs_jsonl.v1","text":"ok"}\n'
        b'{"doc_id":"bad-1","schema_version":"docs_jsonl.v1"}\n'
    ),
}


class XorShift64:
    """Explicit PRNG; deliberately independent of Python's random module."""

    __slots__ = ("state",)

    def __init__(self, seed: int) -> None:
        self.state = seed & MASK64
        if self.state == 0:
            self.state = 0x9E3779B97F4A7C15

    def next_u64(self) -> int:
        x = self.state
        x ^= x >> 12
        x ^= (x << 25) & MASK64
        x ^= x >> 27
        self.state = x & MASK64
        return (self.state * 0x2545F4914F6CDD1D) & MASK64

    def randbelow(self, n: int) -> int:
        """Uniform integer in [0, n) via top-bit rejection sampling."""
        if n <= 0:
            raise ValueError("n must be positive")
        bits = (n - 1).bit_length()
        shift = 64 - bits
        mask = (1 << bits) - 1
        while True:
            candidate = (self.next_u64() >> shift) & mask
            if candidate < n:
                return candidate

    def choice(self, values: tuple[str, ...]) -> str:
        return values[self.randbelow(len(values))]


def noun_phrase(rng: XorShift64, depth: int = 0) -> str:
    parts = [rng.choice(DETERMINERS)]
    if depth < 2 and rng.randbelow(3) == 0:
        parts.append(rng.choice(ADJECTIVES))
    parts.append(rng.choice(NOUNS))
    if depth < 1 and rng.randbelow(4) == 0:
        parts.extend((rng.choice(PREPOSITIONS), noun_phrase(rng, depth + 1)))
    return " ".join(parts)


def clause(rng: XorShift64) -> str:
    parts = [noun_phrase(rng, 1), rng.choice(VERBS), noun_phrase(rng, 1)]
    if rng.randbelow(3) == 0:
        parts.append(rng.choice(ADVERBS))
    return " ".join(parts)


def sentence(rng: XorShift64) -> str:
    parts = [clause(rng)]
    for _ in range(rng.randbelow(3)):
        parts.extend((rng.choice(CONJUNCTIONS), clause(rng)))
    text = " ".join(parts)
    text = text[0].upper() + text[1:]
    return text + rng.choice(PUNCTUATION)


def make_grammar(rng: XorShift64) -> bytes:
    out = bytearray()
    while True:
        line = sentence(rng).encode("ascii") + b"\n"
        if len(out) + len(line) > GRAMMAR_TARGET_BYTES:
            break
        out.extend(line)
    return bytes(out)


def make_markov(rng: XorShift64) -> bytes:
    state = MARKOV_ALPHABET[0]
    out = bytearray()
    for _ in range(MARKOV_SYMBOLS):
        out.append(ord(state))
        stay, leave = MARKOV_WEIGHTS[state]
        draw = rng.randbelow(MARKOV_DENOMINATOR)
        state = MARKOV_ALPHABET[0] if draw < stay else MARKOV_ALPHABET[1]
    # One LF record terminator; it is not a chain state.
    out.append(0x0A)
    return bytes(out)


def make_docs(rng: XorShift64) -> bytes:
    lines = []
    for index in range(1, DOCS_RECORDS + 1):
        record = {
            "schema_version": "docs_jsonl.v1",
            "doc_id": f"doc-{index:04d}",
            "text": sentence(rng),
            "origin": "synthetic",
            "rights": "owner_generated",
        }
        lines.append(
            json.dumps(
                record,
                ensure_ascii=True,
                sort_keys=True,
                separators=(",", ":"),
            )
        )
    return ("\n".join(lines) + "\n").encode("ascii")


def sha256_hex(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def binary_entropy_bits(probability: float) -> float:
    q = 1.0 - probability
    return -probability * math.log2(probability) - q * math.log2(q)


def analytic_entropy_bits() -> float:
    # pi_a = 2/3, pi_b = 1/3 for the transition matrix above.
    return (2.0 / 3.0) * binary_entropy_bits(0.1) + (1.0 / 3.0) * binary_entropy_bits(0.2)


def markov_empirical_stats(data: bytes) -> tuple[dict[str, dict[str, int]], float]:
    sequence = data[:-1]  # exclude the terminal LF, not a chain symbol
    counts = {a: {b: 0 for b in MARKOV_ALPHABET} for a in MARKOV_ALPHABET}
    for left, right in zip(sequence, sequence[1:]):
        counts[chr(left)][chr(right)] += 1
    total = sum(sum(row.values()) for row in counts.values())
    entropy = 0.0
    for row in counts.values():
        row_total = sum(row.values())
        if not row_total:
            continue
        for count in row.values():
            if count:
                p = count / row_total
                entropy -= (row_total / total) * p * math.log2(p)
    return counts, entropy


def build_outputs() -> tuple[dict[str, bytes], dict[str, dict[str, int]], float]:
    rng = XorShift64(SEED)
    files: dict[str, bytes] = {
        "grammar_small.txt": make_grammar(rng),
        "markov_bytes.txt": make_markov(rng),
        "docs.jsonl": make_docs(rng),
    }
    files.update(EDGE_FILES)

    manifest = {
        "schema_version": "synthetic_corpus_manifest.v1",
        "generator": "gen/make_corpora.py",
        "generator_version": GENERATOR_VERSION,
        "seed": f"0x{SEED:016X}",
        "files": [
            {"path": path, "bytes": len(files[path]), "sha256": sha256_hex(files[path])}
            for path in sorted(files)
        ],
        "total_bytes": sum(len(data) for data in files.values()),
    }
    files["MANIFEST.json"] = (
        json.dumps(manifest, indent=2, sort_keys=True, ensure_ascii=True) + "\n"
    ).encode("ascii")

    counts, empirical = markov_empirical_stats(files["markov_bytes.txt"])
    return files, counts, empirical


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--out",
        type=Path,
        default=Path(__file__).resolve().parents[1],
        help="output directory (default: testdata/synthetic)",
    )
    args = parser.parse_args()

    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    files, counts, empirical = build_outputs()
    for name in sorted(files):
        (out / name).write_bytes(files[name])

    print(f"generator={GENERATOR_VERSION} seed=0x{SEED:016X}")
    print(f"wrote={len(files)} files to={out}")
    print(f"total_bytes={sum(len(data) for data in files.values())}")
    print(f"markov_transition_counts={json.dumps(counts, sort_keys=True)}")
    print(f"analytic_H_bits={analytic_entropy_bits():.12f}")
    print(f"empirical_H_bits={empirical:.12f}")


if __name__ == "__main__":
    main()
