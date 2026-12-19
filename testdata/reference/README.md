# REF-01 · PyTorch numerical reference fixtures

This directory contains the reviewed numerical oracle for the first native
model contract (`causal_transformer_decoder.v1`, C7). It is research material:
the Go engine and its tests never import Python, and Python is not required to
run the native test suite.

The formulas, parameter layout and tolerance proposal are in
[`docs/validation/REFERENCE.md`](../../docs/validation/REFERENCE.md).

## Files

| File | Contents |
|---|---|
| `tiny_test_f64.json` | `tiny-test` weights, B=2/T=8 inputs and targets (with `IgnoreIndex`), logits, loss and all 19 parameter gradients in float64 |
| `tiny_test_f32.json` | The same reference in float32 arithmetic, using the same binary32-representable weights |
| `per_ops_f64.json` | RMSNorm, stable softmax/log-softmax at ±10⁴ logits, single-head causal attention, GELU-tanh and extreme cross-entropy with IgnoreIndex |
| `per_ops_f32.json` | The per-operation fixtures in float32 |
| `fd_f64.json` | Float64 finite-difference check of the analytic gradients |
| `markov_entropy.json` | Analytic and empirical conditional entropy of `testdata/synthetic/markov_bytes.txt` |
| `manifest.json` | Recorded library versions, proposed tolerances, fixture hashes and byte sizes |

The six generated JSON artifacts total approximately 1.10 MB, below the
5 MB fixture budget. No datasets, private paths or secrets are included.

## Environment

Recorded in `manifest.json`:

- Python 3.13.2
- NumPy 2.2.6
- PyTorch 2.7.1+cu118 (CPU only; `torch_num_threads: 1`; no CUDA was used)
- Windows `win32`, AMD64

No dependency installation, network access, GPU use, or external model was part
of reproduction.

## Provenance and scope

The deterministic PyTorch generator and an independent NumPy verifier are
preserved with the private REF-01 reference delivery; they are not included in
this public snapshot. This snapshot contains the reviewed values and derivations.

The model is C7's `tiny-test` shape: vocabulary 32, context 8, `d_model` 16,
two layers, two heads, `d_ff` 64 and tied embeddings, for **6,864 parameters**.
Weights are stored in C7's `[in, out]` orientation and transposed explicitly in
the PyTorch operations. The fixture weights are explicit synthetic
binary32-representable values from the committed generator (PCG64 seed
`0x5245463031`); they are **not** the `pcg_sha256_normal.v1` initialization
from C7. Loading them is the intended path: initialization parity remains
MDL-01's responsibility.

The float32 and float64 fixtures use the same numeric weight values, so their
differences isolate arithmetic precision. The float64 run is a reference-only
mode; C7 model configurations remain `dtype: float32`.

See [`docs/validation/REFERENCE.md`](../../docs/validation/REFERENCE.md) for
the derivation of every forward, loss and gradient formula, the `#eval`
tolerance table, the finite-difference method, and the Markov derivation.
