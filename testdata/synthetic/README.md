# Synthetic corpora — SYN-01

Deterministic, owner-generated fixtures for OmAI Engine Phase 0. They contain
**no user data**, require **no network access**, and are produced with the
**Python standard library only**. No engine, provider, GPU, or dependency
installation is involved.

## Scope and provenance

The [SYN-01 task](../../MASTER_TASK_PLAN.md#t-syn-01) uses the standard-library
generator `gen/make_corpora.py` (version `make_corpora.v1`, SHA-256
`d2d76b2e3337d04b29b5dfb13548c68e7e68b6651338f2ddcf5ad47d1a9fac60`).
It seeds xorshift64* with `0x4F4D414953594E01` and applies top-bit rejection
sampling. All corpus bytes are generated locally. The fixtures include no
third-party corpus, model, tokenizer or licensed text.

## Reproduction

Run the public checks from the repository root.

```sh
node --test scripts/public.test.mjs
```

To generate fixtures yourself, pass a destination directory to `--out`.
For example, in PowerShell you can write to a fresh temporary directory.

```powershell
$out = Join-Path ([System.IO.Path]::GetTempPath()) ([System.Guid]::NewGuid().ToString())
python testdata/synthetic/gen/make_corpora.py --out $out
```

Omit `--out` only to regenerate the tracked fixtures in `testdata/synthetic`.
The generator writes 11 fixture files and `MANIFEST.json`. It leaves its own
source, `EXPECTED.md`, `.gitattributes` and this README unchanged.
Git attributes preserve all fixture bytes and exempt only `spaces.txt` and
`crlf.txt` from trailing-space checks.

The original hashes were verified with Python 3.13.14.

## Emitted files

Corpus artifacts total **260,495 bytes** (258,672 bytes of fixtures plus the
1,823-byte `MANIFEST.json`). With the two documentation files added, the whole
directory remains well below the 1 MB card limit.

| File | Bytes | SHA-256 | Purpose |
|---|---:|---|---|
| `MANIFEST.json` | 1,823 | `957cda05ddd14e23a2aafc6a5d5037b83a2323324a6eff8d38c8db2674aa954f` | Machine-readable sizes and hashes |
| `bom.txt` | 25 | `05417043c80c9aa7fe1ffe6a007760cdb4d0305a33ef9a637041a6ef2f8b35b2` | UTF-8 BOM prefix case |
| `crlf.txt` | 20 | `c8dba68945249de9b4faed72b89e041e3df77ffff885122599e6c2f7c65a68b2` | CRLF line endings |
| `docs.jsonl` | 25,666 | `38443f2b7c1be98cfed11a660fd5ba739d9f1c9e3fed131f80707a3704e410ec` | Valid JSONL, 128 records |
| `duplicates.txt` | 28 | `9b5a10f6eed5d336388eae1084bccdc408af81739f6c8abe6290b1cdea6d4152` | Repeated lines for dedup tests |
| `empty.txt` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | Empty input |
| `empty_lines.txt` | 13 | `186930b8015fc2c4699388450350fb8eed86e45c621048808d81f2dc5da59650` | Empty records inside a text file |
| `grammar_small.txt` | 199,975 | `c5d24fbf0cd664a82e635e9ca1736f45f946da3afecdd059236965e4930d5d39` | ~200 KB deterministic grammar corpus |
| `invalid_utf8.bin` | 22 | `c992e8a69dd9dc07fd46e1233d98d37e72843a6b417ef0904849237fbd9bc34c` | Invalid UTF-8 rejection case |
| `markov_bytes.txt` | 32,769 | `367ef58cbafc9fa384240aae18e2e8a04e5187a8c03fcfc775b0c6e74f041b86` | 32,768-symbol Markov chain + LF terminator |
| `missing_field.jsonl` | 115 | `7c1d551a3a0eb74b2b9f003c60987e35027d2e6e91752431887ce7f430af91dc` | JSONL record with a missing `text` field |
| `spaces.txt` | 39 | `c6258a87c76a89396a43d76c94865e570ba24d6ca432f03a5de9e0837a130557` | Leading/trailing spaces and whitespace-only line |

`docs.jsonl` records use `schema_version: "docs_jsonl.v1"` with `doc_id`,
`text`, `origin`, and `rights` keys, serialized as ASCII JSON with sorted keys
and compact separators. `missing_field.jsonl` intentionally omits `text` on the
second record.

## Reproducibility

Two independent runs with Python 3.13.2 reproduced all 12 files byte for
byte. Each run matched the file sizes and SHA-256 values in the table.

The generator also prints `analytic_H_bits`, `empirical_H_bits`, and exact
transition counts on every run. See `EXPECTED.md` for the derivation.

## Downstream use

- **REF-01:** use `markov_bytes.txt` with `EXPECTED.md` to check a bigram or
  first-order reference calculation. Distinguish the analytical stationary
  entropy from the finite-sample empirical entropy.
- **DAT-01:** use `grammar_small.txt` for deterministic import/split hash tests,
  `docs.jsonl` for the valid JSONL path, and the remaining fixtures for invalid
  UTF-8, BOM, CRLF, empty input, empty records, whitespace, duplicates, and
  missing-field rejection.
