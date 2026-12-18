# CMP-01 Part A — GoMLX feasibility on Windows

**Part A covers source inspection and test design. Part B is pending.** No build, dependency installation, training run, GPU test or benchmark result is claimed here.

The question is whether a CPU-only GoMLX backend can meet the [native interface proposal](../../../docs/architecture/engine/CONTRACTS_V1_PROPOSAL.md) on Windows. The smallest decisive experiment checks forward evaluation, gradients, optimizer state and exact resume before investigating throughput.

## Candidate dependency set

| Module | Inspected revision | Relevant requirements |
| --- | --- | --- |
| [GoMLX v0.28.11](https://raw.githubusercontent.com/gomlx/gomlx/v0.28.11/go.mod) | `f843be677de21167325d18a0e6fe1d1e3e9220fc` | Go 1.27, Compute v0.1.9, compute-onnx v0.1.8, go-xla v0.4.8 |
| [Compute v0.1.9](https://raw.githubusercontent.com/gomlx/compute/v0.1.9/go.mod) | `e488f3060b3677d84a19acb5f57bbe093687734a` | Go 1.27 |
| [Compute v0.1.45](https://raw.githubusercontent.com/gomlx/compute/v0.1.45/go.mod) | `44662b8cc7064d84ffb5009e7b2aa339da59690f` | Go 1.26.0 |
| [Compute CUDA v0.1.10](https://raw.githubusercontent.com/gomlx/compute-cuda/v0.1.10/go.mod) | `7fd24e82aafabc70f119851192f94771c62893ff` | Go 1.27, Compute v0.1.45, purego v0.11.3 |

The [GoMLX graph calls](https://raw.githubusercontent.com/gomlx/gomlx/v0.28.11/core/graph/gen_compute_ops.go) use `RNGBitGenerator(state, shape)` and `FusedLayerNorm(x, axes, epsilon, gamma, beta)`. They match Compute v0.1.9. Compute v0.1.45 adds an [RNG algorithm argument](https://raw.githubusercontent.com/gomlx/compute/v0.1.45/ops.go) and uses [a configuration object for layer normalization](https://raw.githubusercontent.com/gomlx/compute/v0.1.45/ops_fused.go). Adding the inspected CUDA module to this graph would select Compute v0.1.45 under Go's minimal version selection. The resulting signatures are incompatible even if the test never calls those operators. Build tags alone cannot lower a selected module version.

Start the CPU evaluation with GoMLX v0.28.11 and Compute v0.1.9 in an isolated module. Register `github.com/gomlx/compute/gobackend` explicitly. Avoid the default backend bundle and its potential XLA auto-installation on Windows. Resolve CUDA compatibility separately. The inspected [GoMLX](https://raw.githubusercontent.com/gomlx/gomlx/v0.28.11/LICENSE), [Compute](https://raw.githubusercontent.com/gomlx/compute/v0.1.9/LICENSE) and [Compute CUDA](https://raw.githubusercontent.com/gomlx/compute-cuda/v0.1.10/LICENSE) licenses are Apache-2.0. Check the exact transitive graph, artifacts and distribution terms before adoption.

## Conditions for Part B

Wait for Phase 1 approval, an explicitly approved Go toolchain and exact dependencies, and integrated verification and resource controls (VRF-01 and RES-01). Confirm the applicable CPU, memory, storage and time limits before starting. Reserve the CPU exclusively for benchmarks and check available memory against the budget plus headroom. This design grants no permission to install software, run a benchmark or use CUDA.

Once authorized, use a separate module for the experiment. Leave the engine's root module unchanged. Target `windows/amd64` with `CGO_ENABLED=0` and `GOTOOLCHAIN=local`. Record the Go version, effective build settings, resolved module versions and SHA-256 of `go.sum`. Run `go vet ./...` and `go test -count=1 ./...` separately from that module. Select `go:parallelism=N` via `compute.NewWithConfig` or `GOMLX_BACKEND` and `compute.New`. Verify the backend identity, separate logs from machine-readable results and release all tensors, executors and backend resources.

## Numerical checks

Use a fixed two-example fixture. Labels are zero-based. Compute logits with `MatMul`, then apply `Softmax` along the last axis in an explicitly shaped `graph.NewExec` graph.

```text
X = [[1, 2], [0, 1]]       W = [[ln(2), 0], [1, 1]]       labels = [0, 1]
XW = [[2 + ln(2), 2], [1, 1]]
P = [[2/3, 1/3], [1/2, 1/2]]
L = -ln(2/3) - ln(1/2) = ln(3)
dW = transpose(X) × (P - one_hot(labels)) = [[-1/3, 1/3], [-1/6, 1/6]]
```

Gather the two target `LogSoftmax` entries using int32 row and class indices. Sum their negatives. Record any unsupported scatter operation during the gather backward pass. Compare `graph.Gradient(loss,W)[0]` with the analytical result and require finite, nonzero gradients. This fixture sums negative log likelihood. The production C8 loss averages over valid targets, so its gradient for these two examples is half the displayed value.

Repeat with a small seeded case (seed 42). For each weight, evaluate the loss independently in float64 with max-shifted logits. Use central differences `(L(w+h) - L(w-h)) / (2h)` with `h = 1e-5`. Require finite values and compare each element using `abs(actual - expected) <= atol + rtol * abs(expected)`.

| Comparison | Proposed absolute tolerance | Proposed relative tolerance |
| --- | ---: | ---: |
| Float32 outputs vs. reference | 1e-5 | 1e-4 |
| Float32 gradients vs. analytical gradients | 1e-5 | 1e-3 |
| Float64 central differences vs. analytical gradients | 1e-8 | 1e-6 |

## Training and exact resume

1. Use a synthetic, linearly separable batch of 16, a 4 → 8 → 2 MLP and seed 42. Record the batch, activation and initialization. With `model.NewStore` and `model.NewExec`, set training mode before constructing variables. Use the stock float32 Adam graph with learning rate 0.01, betas 0.9 and 0.95, epsilon 1e-8 and weight decay 0.1. Apply `UpdateGraph` for 200 steps. Save the loss trace and require finite values with final loss below initial loss.
2. After a nonzero step, enumerate `store.IterVariables()`. Capture each path, shape, dtype, training flag and value. Preserve parameter and moment data with `tensors.CopyFlatData[float32]`. Preserve counter dtypes. Check for four trainables, eight moments and three scalars including int64 `/global_step`, float32 `/AdamOptimizer/step` and the stored learning rate. Explain any discrepancy.
3. Compile a fresh graph to materialize slots without an update. Validate paths, lengths, shapes, dtypes, flags and counter consistency before using `FromFlatDataAndDimensions` and `SetValue`. Supply the identical next batch and learning rate. Compare next loss and all float32 state bit for bit, and counters exactly. Require independent reproduction.
4. Repeat in independent processes at parallelism 1 and 8, at least twice each within the approved resource limits. Compare next-step and final digests within each setting. Report cross-setting differences separately.

The stock optimizer only tests graph state handling. C2 and C8 require named `<param>.adam_m` and `<param>.adam_v` slots, an int64 step, selective weight decay, global L2 clipping, a host-controlled learning rate and unchanged state on nonfinite input. The stock graph updates in place and applies decay uniformly. Consider computing candidate updates, validating them on the host and replacing state atomically. A float32 counter loses unit resolution at 2²⁴. C12 must also compare 20 uninterrupted steps with 10 steps followed by resume to 20, restoring the sampler and schedule with warmup 4 and horizon 20.

## Measurements and decision

- Benchmark square float32 matrix multiplication at sizes 512 and 1024 for parallelism 1, 4 and 8 within the approved limits. Three raw 1024 × 1024 float32 matrices occupy 12 MiB before workspace. Fix inputs, warm up and synchronize output before stopping the timer. Report sample count, median, spread in seconds and `2N³ / elapsed_seconds / 1e9` GFLOP/s.
- At sequence length 256, record model dimensions, graph construction and compilation time, inclusion of tracing, first-call time, steady-state execution and host copies separately. Probe float32 and float64 matmul, softmax and backward operations, int32 gather indices, int64 scalar state and boolean masks. Record unsupported operations.
- Report artifact hashes, resource limits, thread settings, reproducibility and failures without private machine identifiers. Compare the results with the native acceptance criteria before recommending a backend. Document an alternative if the CPU version set fails.
