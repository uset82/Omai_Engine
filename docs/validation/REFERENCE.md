# REF-01 — Numerical reference: forward, loss and gradients

Status: reviewed numerical reference material for C7's
`causal_transformer_decoder.v1` and the input to CMP-04, CMP-05, MDL-01 and
REF-02. The fixtures live in
[`testdata/reference/`](../../testdata/reference/README.md). Python is research
tooling only; no runtime or Go test imports it.

The deterministic PyTorch generator and an independent NumPy verifier are
preserved with the private REF-01 reference delivery; they are not part of this
public snapshot. This snapshot contains the reviewed values and derivations.
`manifest.json` records all fixture file hashes, byte sizes, recorded library
versions and proposed tolerances.

Recorded environment: Python **3.13.2**, NumPy **2.2.6**, PyTorch
**2.7.1+cu118** on `win32`/AMD64, CPU only (`torch_num_threads: 1`, no CUDA),
no network, no dataset, no external model and no dependency installation. The
private generator reproduced its seven files byte-identically in two temporary
regenerations.

<a id="eval"></a>
## Eval tolerances (REF-01 proposal)

For an actual value `a` and reference `b`, use:

```text
abs(a - b) <= atol + rtol * abs(b)
```

REF-01 proposes these bounds for independent implementations:

| Comparison | rtol | atol |
|---|---:|---:|
| float32 forward: logits and mean loss against the float32 fixture | `1e-4` | `1e-5` |
| float32 parameter gradients against the float32 fixture | `1e-3` | `1e-5` |
| float64 analytic gradients vs float64 central finite differences | relative error <= `1e-6` | floor `1e-12` in the denominator |

The float32 bounds compare Go float32 arithmetic with the float32 fixture;
they are not a licence to compare float32 with a float64 reference. The
float64 finite-difference criterion is
`abs(analytic - estimate) / max(abs(estimate), 1e-12) <= 1e-6`. Deterministic
CPU paths still owe the bitwise equality required by C8/AT-07; a tolerance
never weakens that requirement. These values are the REF-01 proposal; the
accepter/CON-01 owner freezes them in this section.

## 1. Conventions

- Tensors are row-major. With row vectors, a linear map is `y = x · W`, where
  `W` has shape `[in, out]` (C0 §7). PyTorch's `F.linear` expects
  `[out, in]`, so this reference stores and reads every weight in C7
  orientation and explicitly passes `W.transpose(-2, -1)` to `F.linear`.
  The independent NumPy verifier in the private reference delivery instead uses `x @ W` directly.
- There are no biases anywhere in C7's transformer.
- `IgnoreIndex = -1` (C1). Targets equal to `-1` contribute neither to the
  numerator nor to the denominator of the mean loss, and their logits receive
  zero gradient. Targets are flattened row-major (`batch` then `time`).
- The float64 run is a reference-only mode used to expose gradient errors.
  C7's persisted configuration remains `dtype: "float32"`.
- `loss` is the C8 mean cross-entropy in nats over non-ignored targets.
  `sum_nats` is the unreduced negative log-likelihood of those targets.

## 2. C7 tiny-test graph

`tiny-test` is the C7 preset with `V = 32`, `T = 8`, `d = 16`, `L = 2`,
`h = 2`, `d_ff = 64`, `norm_type = rmsnorm`, `norm_eps = 1e-5`,
`activation = gelu_tanh`, learned positions, tied embeddings, no dropout.
`manifest.json` carries the full `model_config.v1` object. The fixture uses
`B = 2`, `T = 8`.

The stable parameter order and weight-decay membership are exactly C7's:

| Parameter | Shape | Weight decay |
|---|---|---:|
| `tok_emb.weight` | `[32, 16]` | yes |
| `pos_emb.weight` | `[8, 16]` | yes |
| `blocks.{i}.attn_norm.weight` | `[16]` | no |
| `blocks.{i}.attn.wq.weight`, `.wk`, `.wv`, `.wo` | `[16, 16]` | yes |
| `blocks.{i}.mlp_norm.weight` | `[16]` | no |
| `blocks.{i}.mlp.w_in.weight` | `[16, 64]` | yes |
| `blocks.{i}.mlp.w_out.weight` | `[64, 16]` | yes |
| `final_norm.weight` | `[16]` | no |

There is no `lm_head.weight` because `tie_embeddings = true`; there are no
biases. This is **19 tensors and 6,864 parameters**:

```text
V·d + T·d + L·(4d² + 2·d·d_ff + 2d) + d
= 32·16 + 8·16 + 2·(4·16² + 2·16·64 + 2·16) + 16
= 512 + 128 + 2·3104 + 16
= 6,864
```

### 2.1 RMSNorm

For row vector `x` of width `d` with non-unit gain `gamma`:

```text
r = sqrt((1/d) · Σ_j x_j² + eps)
y_j = gamma_j · x_j / r
```

`eps` is **inside** the square root. This is the formula used by both the
PyTorch graph and the independent NumPy verifier. For every block,
`Attn` sees `RMSNorm(x; attn_norm.weight)` and `MLP` sees
`RMSNorm(x; mlp_norm.weight)`; the final RMSNorm is applied before the head.

Given an upstream gradient `g = ∂L/∂y` (row-wise):

```text
c       = Σ_l g_l · gamma_l · x_l
∂L/∂x_j = gamma_j · g_j / r  −  x_j · c / (d · r³)
∂L/∂gamma_j = Σ_rows g_j · x_j / r
```

Derivation: `∂r/∂x_j = x_j/(d·r)` and
`∂(x_i/r)/∂x_j = δ_ij/r − x_i·x_j/(d·r³)`. Summing over `i` gives the first
formula; differentiating `gamma` directly gives the second.

### 2.2 Multi-head causal self-attention

Let `H = n_heads`, `d_h = d/H`, and `u = RMSNorm(x; attn_norm.weight)`. For
each layer and head `k`:

```text
q = u · W_q,  k = u · W_k,  v = u · W_v          (shapes [d, d])
Q[h,i] = q[i, h·d_h : (h+1)·d_h], alike for K and V
S[h,i,j] = (Q[h,i] · K[h,j]) / sqrt(d_h)           (j <= i)
S[h,i,j] = -infinity                               (j > i)
A[h,i,·] = softmax_j(S[h,i,·])
O[h,i]   = Σ_j A[h,i,j] · V[h,j]
y[i]     = concat_h(O[h,i]) · W_o
x'       = x + y
```

The causal mask is strict upper exclusion (`j > i`). Scores are scaled by
`1/sqrt(d_h)`. `attention_weights` in `per_ops_f64.json` is `A`; its upper
triangle is exactly zero and every row sums to one.

With upstream `G = ∂L/∂O`, per head and position:

```text
∂L/∂V     = Aᵀ · G
∂L/∂A     = G · Vᵀ
∂L/∂S_ij  = A_ij · ( ∂L/∂A_ij − Σ_k A_ik · ∂L/∂A_ik )
∂L/∂S     = 0 where j > i
∂L/∂Q_i   = (1/sqrt(d_h)) · Σ_j ∂L/∂S_ij · K_j
∂L/∂K_j   = (1/sqrt(d_h)) · Σ_i ∂L/∂S_ij · Q_i
```

These are the softmax Jacobian `diag(A) − AAᵀ` applied row-wise, followed by
the scaled `QKᵀ` derivatives. Gradients then flow through the projections:
for the per-layer input `u`, `∂L/∂W_q = uᵀ·∂L/∂q`, etc.; heads are
re-concatenated before `W_o`.

### 2.3 MLP and GELU-tanh

```text
h = RMSNorm(x; mlp_norm.weight)
z = h · W_in
GELU_tanh(z) = 0.5 · z · (1 + tanh(a · (z + 0.044715·z³))),  a = sqrt(2/π)
x' = x + GELU_tanh(z) · W_out
```

Its derivative is:

```text
u   = a · (z + 0.044715·z³)
t   = tanh(u)
dGELU/dz = 0.5·(1+t) + 0.5·z·(1−t²)·a·(1 + 3·0.044715·z²)
```

This is the tanh approximation of GELU, not the exact-erf form.

### 2.4 Embeddings, tied head and loss

```text
x⁰[t] = tok_emb.weight[input[t]] + pos_emb.weight[t]    (t = 0..T−1)
logits[t] = RMSNorm(x_final[t]; final_norm.weight) · tok_emb.weightᵀ
```

Because the embedding is tied, `tok_emb.weight` receives both the lookup
gradient and the output-head gradient:

```text
∂L/∂tok_emb.weight += h_finalᵀ · G_logits       (output-head term, [V,d])
∂L/∂tok_emb.weight[token] += ∂L/∂x⁰[token]      (lookup term)
```

For valid targets `V` (`y_t != -1`), with `N = |V|` and
`p_t = softmax(logits_t)`:

```text
sum_nats = −Σ_{t∈V} log p_t[y_t]
L        = sum_nats / N
∂L/∂logits_t = (p_t − onehot(y_t)) / N   if t∈V
             = 0                         if t∉V
```

The softmax is computed via log-sum-exp stabilization:
`log_softmax(z) = z − max(z) − log Σ exp(z − max(z))`.

For RMSNorm and attention, the formulas above give the remaining chain-rule
terms. In code the backward pass is PyTorch autograd on the explicit graph;
The independent NumPy verifier of the private reference delivery re-derives the
per-op gradients and recomputes the tiny forward in NumPy without autograd.

## 3. Tiny-test fixtures

`tiny_test_f64.json` and `tiny_test_f32.json` both contain:

- `model_config`, `parameter_count = 6864`, `param_specs` (name, shape,
  `numel`, `weight_decay`);
- `weights` keyed by the stable C7 order; every array has its C7 shape
  (`[in,out]` for linear maps);
- `inputs` (2×8 token IDs), `targets` (2×8, with three `-1` entries),
  `ignore_index = -1`;
- `logits` (2×8×32), `loss`, `sum_nats`, `loss_tokens = 13`;
- `gradients` for every one of the 19 parameters.

The same numeric weights are used in both dtypes. They were sampled once and
rounded to binary32, so float32 versus float64 comparisons isolate arithmetic
precision. The fixture weights are explicit synthetic values (PCG64 seed
`0x5245463031`); they are **not** the C7 `pcg_sha256_normal.v1`
initialization. Loading them is the contract of this fixture; initialization
parity remains MDL-01's responsibility.

| Quantity | float64 | float32 |
|---|---:|---:|
| `loss` | 3.6868544221544854 | 3.686854362487793 |
| `sum_nats` | 47.92910748800831 | 47.929107666015625 |
| `loss_tokens` | 13 | 13 |

Comparing the float32 fixture to the float64 fixture with the proposed bounds
passes: the largest normalized logits error is about `0.0077` of the allowed
bound and the largest normalized gradient error about `0.0029` of its bound.
This is a sanity check on the proposed tolerances, not a substitute for a Go
implementation test.

### 3.1 Float64 central-difference check

`fd_f64.json` records 500 coordinate checks: 30 deterministic coordinates per
parameter tensor, capped by `numel` (the five 16-entry norm vectors therefore
use all 16 entries). Coordinates are chosen without replacement with PCG64
seed `0x5245463032` and sorted within each tensor.

For a coordinate `θ`, the central differences at `h = 5e-4` and `h/2` are:

```text
D(h)   = (L(θ+h) − L(θ−h)) / (2h)
D(h/2) = (L(θ+h/2) − L(θ−h/2)) / h
FD     = (4·D(h/2) − D(h)) / 3
```

The Richardson combination removes the leading `O(h²)` central-difference
truncation term. Without it, the smallest sampled gradients (order `10⁻⁶`)
are dominated by float64 cancellation. Observed over all 500 samples:

- maximum absolute error: `3.474589078912224e-12`;
- maximum relative error
  `abs(analytic − FD) / max(abs(FD), 1e-12)`: `3.6898294799982965e-07`;
- all 500 are within the proposed relative bound `1e-6`.

The independent NumPy verifier re-evaluates the tiny forward and obtains the
same logits/loss (within `1e-11`) and re-computes the finite-difference sample
without PyTorch autograd.

## 4. Per-operation fixtures

`per_ops_f64.json` and `per_ops_f32.json` contain the following cases. Each
case has inputs and upstream gradients; all values are also in float32.

### 4.1 `rmsnorm`

Input 2×4 rows, non-unit gain `[1.25, 0.8, 1.1, 0.9]`, `eps = 1e-5`, upstream
2×4. First-row output: `[0.3311326245190439, -0.42384975938437625,
1.1655868383070347, 1.4304929379222697]`. `grad_weight` is
`[-0.11582817259566744, -1.804104087078807, 0.935483787259298,
-2.135873674133831]`. The formulas and backprop are those in §2.1.

### 4.2 `softmax_extreme`

Logits are three rows with entries from `{−10000, 0, +10000}`. The stable
softmax is:

```text
[[1, 0, 0],
 [0, 0, 1],
 [0.5, 0.5, 0]]
```

and log-softmax is:

```text
[[0, −10000, −20000],
 [−20000, −10000, 0],
 [−ln2, −ln2, −20000−ln2]]
```

Every value is finite. For a fixed upstream `U`, the logits gradient is
`p ⊙ (U − Σ_j p_j U_j)`; the fixture records it as `grad_logits`.

### 4.3 `causal_attention_single_head`

`q`, `k`, `v` are 4×3 (T=4, d_h=3), `scale = 1/sqrt(3)`. `scores_unmasked`
holds `q kᵀ scale`; the causal mask sets `j > i` to `−∞`.
`attention_weights` has, for example, first row `[1,0,0,0]` and last row
`[0.24360601855136416, 0.16450715409162955, 0.28143170567328063,
0.3104551216837258]`. `output`, `upstream`, `grad_q`, `grad_k` and `grad_v`
follow the formulas in §2.2. The upper triangle is zero; changing a future
value cannot change an earlier output because its weight is zero.

### 4.4 `gelu_tanh`

Inputs `[-4, -2, -1, -0.5, 0, 0.25, 0.5, 1, 2, 4]`. The output begins with
`-7.024594819227126e-05` and ends with `3.9999297540518075`; the derivative is
applied to the recorded upstream. The formula and derivative are in §2.3.

### 4.5 `cross_entropy_extreme`

Four rows of logits with targets `[2, 1, -1, 0]`:

```text
[[10000, 0, -10000],     target 2  -> 20000 nats
 [-10000, 0, 10000],     target 1  -> 10000 nats
 [0, -10000, 10000],     target −1 -> ignored
 [0, 0, -10000]]         target 0  -> ln 2 nats
```

Hence `sum_nats = 30000 + ln 2 = 30000.69314718056`, `tokens = 3` and
`mean_loss = 10000.231049060187`. `grad_logits` is the stable softmax minus
the one-hot target, divided by 3, and zero on the ignored row. No exponent
overflows; the row-wise log-sum-exp offset is `10000`, `10000`, `10000` and
`0` respectively.

## 5. Markov entropy for `markov_bytes.txt`

This follows and independently confirms `testdata/synthetic/EXPECTED.md`.
The file is 32,768 chain symbols (bytes `a`/`b`) followed by one LF
terminator that is excluded from all counts and entropy calculations.
Source size is 32,769 bytes and SHA-256 is
`367ef58cbafc9fa384240aae18e2e8a04e5187a8c03fcfc775b0c6e74f041b86`.

Transition matrix (rows current, columns next) is
`P = [[0.9, 0.1], [0.2, 0.8]]`. Solving `π = πP`, `π_a + π_b = 1` gives
`π = (2/3, 1/3)`. With `h(p) = −p log₂ p − (1−p) log₂(1−p)`, the analytic
conditional entropy is:

```text
H(X_t | X_{t−1}) = π_a h(1/10) + π_b h(2/10)
                 = 0.553306427355308 bits/symbol
                 = 0.383522790107028 nats/symbol
```

The empirical counts over the 32,767 adjacent pairs of this exact file are:

| from \ to | a | b | row total |
|---|---:|---:|---:|
| a | 19,511 | 2,228 | 21,739 |
| b | 2,227 | 8,801 | 11,028 |

The empirical conditional entropy is
`H_emp = −Σ_i Σ_j (c_ij/N) log₂(c_ij/c_i·) = 0.5606235902598007 bits/symbol
= 0.3885946609439748 nats/symbol`. The small difference from the analytic
value is finite-sample variation; the analytic value is the chain's entropy
rate and the empirical value is a measurement of this fixture.
`markov_entropy.json` records the counts, row totals, probabilities,
stationary distribution and both values.

## 6. Reproduction and limits

The artifacts are listed with byte sizes and SHA-256 hashes in
`testdata/reference/manifest.json`. The private reference delivery's
deterministic generator writes no timestamps and uses only relative paths; its
reproduction check verified two fresh temporary regenerations byte for byte.
Recorded Python, NumPy and PyTorch versions are in `manifest.json`; the
reference is CPU-only.

This delivery covers forward, mean cross-entropy with `IgnoreIndex`, every
parameter gradient, the five per-op cases and Markov entropy. It does not
cover AdamW, LR schedules, clipping, evaluation metrics, checkpoints,
generation or a Go implementation; those belong to REF-02, CMP-04/CMP-05 and
later tasks. It does not claim C7 initialization parity (see §3), GPU or
float16 behavior, or any runtime dependency on Python.
