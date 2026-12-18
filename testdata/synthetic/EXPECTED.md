# SYN-01 — Expected values for the synthetic corpora

This document is part of the Phase 0 synthetic fixture set. It gives the
analytical reference for `markov_bytes.txt` and separates that derivation from
measurements of the generated file. No user data is involved.

## 1. Markov source definition

`markov_bytes.txt` is a first-order, time-homogeneous Markov chain over two
byte states:

- `a` = `0x61`
- `b` = `0x62`

Initial emitted symbol: `a` (the state is emitted before the first transition).

Transition matrix (rows = current state, columns = next state):

| from \ to | `a` | `b` |
|---|---:|---:|
| `a` | 9/10 | 1/10 |
| `b` | 2/10 | 8/10 |

The generator uses integer weights out of 10 with top-bit rejection sampling
from an explicit xorshift64* PRNG seeded with `0x4F4D414953594E01`. It does not
use Python's `random` module, so the byte stream does not depend on Python's
internal PRNG implementation.

The file contains exactly 32,768 chain symbols followed by a single LF record
terminator (`0x0A`). That LF is **not** a chain state and is excluded from all
counts and entropy calculations below.

## 2. Stationary distribution

Let `π = (π_a, π_b)` satisfy `π = πP` and `π_a + π_b = 1`.

```text
π_a = (9/10)π_a + (2/10)π_b
  ⇒ (1/10)π_a = (2/10)π_b
  ⇒ π_a = 2π_b
  ⇒ π_a = 2/3, π_b = 1/3
```

## 3. Analytical conditional entropy

For a binary distribution with probability `p`:

```text
h(p) = -p·log2(p) - (1-p)·log2(1-p)
```

The conditional entropy of the next symbol given the current symbol, in the
stationary regime, is:

```text
H(X_t | X_(t-1)) = π_a·h(1/10) + π_b·h(2/10)
                 = (2/3)·0.468995593589281
                 + (1/3)·0.721928094887362
                 = 0.553306427355308 bits/symbol
                 = 0.383522790107028 nats/symbol   (× ln 2)
```

For a first-order chain this conditional entropy is also the entropy rate. A
correctly fitted first-order model evaluated on stationary samples should
approach this value as cross-entropy per predicted symbol.

## 4. Finite-sample observation for the committed fixture

This is a **measurement of this particular generated file**, not the analytical
target above.

Transition counts over the 32,767 adjacent pairs (the terminal LF excluded):

| from \ to | `a` | `b` | row total |
|---|---:|---:|---:|
| `a` | 19,511 | 2,228 | 21,739 |
| `b` | 2,227 | 8,801 | 11,028 |

Empirical transition rates:

```text
P(a|a) = 19511/21739 = 0.897511385
P(b|a) =  2228/21739 = 0.102488615
P(a|b) =  2227/11028 = 0.201940515
P(b|b) =  8801/11028 = 0.798059485
```

Empirical conditional entropy of the emitted sequence:

```text
H_empirical = 0.560623590260 bits/symbol
            = 0.388594660944 nats/symbol
```

The small difference from the analytical value is expected: the fixture is one
finite sample from the chain, generated with a fixed seed. `REF-01` should use
the analytical value when discussing the chain itself, and the empirical value
when validating a bigram calculation over this exact file. Any tolerance must
be stated explicitly by the consumer.

## 5. Reproducing the numbers

From the worktree root:

```powershell
python testdata/synthetic/gen/make_corpora.py --out $env:TEMP\omai-syn-01-verify
```

The generator prints `analytic_H_bits`, `empirical_H_bits`, and the exact
transition counts on every run. `MANIFEST.json` records byte sizes and SHA-256
values for every emitted fixture.
