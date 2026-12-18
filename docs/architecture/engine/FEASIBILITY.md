# Feasibility of the local engine

[Engineering guide](MASTER_TASK_PLAN.md) · [GoMLX study](../../../lanes/codex/CMP-01/SPIKE_DESIGN.md) · [Dependency inventory](../../research/UPSTREAM_LICENSES.md)

**Working hypothesis.** A Windows-native CPU implementation can support the local workflow at a scale of roughly one to ten million parameters. First prove numerical correctness, state export and deterministic resume. Then measure throughput and memory. The values below are planning estimates and proposed limits. They do not establish runtime compatibility.

## Backend decision

The inspected [GoMLX module](https://github.com/gomlx/gomlx/blob/v0.28.11/go.mod) and [Compute backend](https://github.com/gomlx/compute/tree/v0.1.9) form the candidate CPU pair. Register the pure-Go backend explicitly so a local run can avoid unrelated backend installers. Target Windows amd64 without CGO. Place graph construction and autodiff behind [C8](CONTRACTS_V1_PROPOSAL.md#c8) and persist named host tensors independently of the runtime.

The [inspected CUDA module](https://github.com/gomlx/compute-cuda/blob/v0.1.10/go.mod) requires a newer Compute interface. Its selected version changes the random-bit and fused normalization signatures expected by the graph generator. A build tag cannot lower the selected module version. Keep the CPU graph independent until a reviewed version set builds and passes the original CPU checks. Record the exact dependency graph and notices before shipping any implementation.

The [CMP-01 experiment design](../../../lanes/codex/CMP-01/SPIKE_DESIGN.md) defines the first acceptance evidence. Test matrix multiplication and softmax, compare a nonzero analytic gradient with autodiff and finite differences, and confirm a two-layer network learns. Restore every parameter and optimizer slot in a fresh graph and repeat the next update. Require independent reproduction. Measure deterministic behavior at different parallelism levels, compile latency, dtype support and matrix throughput separately.

If optimizer state cannot round-trip, investigate expressing AdamW in graph operations against the same reference vectors. If the CPU backend itself fails, document the defect and compare alternatives under a new decision. WSL2 with XLA would change the deployment target. Porting a CPU reference would require independent tests, license review and maintenance. Keep both outside the default path.

## Capacity model

With tied embeddings the proposed decoder has `V·d + T·d + L·(4d² + 2·d·d_ff + 2d) + d` parameters. `V` is vocabulary size, `T` context length, `d` hidden width, `L` layer count and `d_ff` feed-forward width. The table uses [C7 presets](CONTRACTS_V1_PROPOSAL.md#c7) with vocabulary 4,096 for the larger models. Count four bytes per F32 scalar. Two AdamW moment arrays bring the checkpoint tensor estimate to twelve bytes per parameter.

| Preset | Parameters | Weights in bytes | Weights and moments in bytes |
|---|---:|---:|---:|
| `tiny-test` | 6,864 | 27,456 | 82,368 |
| `small-1m` | 1,328,256 | 5,313,024 | 15,939,072 |
| `medium-6m` | 5,836,032 | 23,344,128 | 70,032,384 |
| Upper planning case | 10,000,000 | 40,000,000 | 120,000,000 |

These counts omit headers, gradients, activations, staging copies, workspaces and runtime caches. Peak memory must be measured. Allow for the previous checkpoint and the staged replacement to coexist. Estimate training work as roughly `6·P + 6·L·T·d` floating-point operations per token for parameter count `P`. Actual throughput depends on memory traffic, attention kernels and graph overhead. No throughput floor is promised.

### Reference resource policy

- Keep default unit tests offline and CPU-only. Aim for less than five minutes and about 2 GB of RAM. Use small checked-in fixtures with deterministic generators. The native test path must work without Python.
- Allow a single heavy run on each host with at most 8,192 MB host memory by default and at least 4 GB additional headroom. Enforce a 50 GB free disk reserve and check capacity again before publishing. Keep three recent checkpoints by default and protect the selected best checkpoint.
- Set a default experiment wall limit of 3,600 seconds. Treat paid, overnight or over-two-hour experiments as separate decisions. [C9](CONTRACTS_V1_PROPOSAL.md#c9) covers resource ownership and failed cleanup.
- In the optional native GPU study reserve `gpu0` exclusively, cap the proposed job at 5,000 MB and require at least 1,024 MB free above its expected device use. Resolve the driver and library identities for the tested process. Never change a system-wide search path or redistribute runtime libraries by implication. [External worker limits](ADR_018_EXTERNAL_PROVIDERS.md#proposed-bounded-pilot) are independent.

## Measurement and exit criteria

For [BEN-01](../../../MASTER_TASK_PLAN.md#t-ben-01), measure each decoder preset at CPU parallelism 1, 4 and 8 where available. Record machine capabilities and current free resources without machine identifiers. Use identical seeds and inputs. Separate graph compilation, warmup, sustained training, evaluation and checkpoint I/O. Report tokens per second, step duration, peak RSS, device usage where observed, checkpoint size and save/load times. Reproduce the CPU figures within 15% and explain variance before recommending defaults.

A GPU comparison needs the CLI milestone, D8 and a reviewed compatible graph. Require a real kernel before reporting an active GPU. Use the same initializer and batches as CPU, disable TF32 for the parity run, compare loss over 50 steps within `1e-3` relative and logits within `1e-4` relative, and monitor device use throughout. An absent or unsupported accelerator requires an explicit skip or typed error. A CPU fallback requires explicit selection and a recorded reason.

## Reference implementations and attribution

These projects provide design and testing ideas. Review [licenses](../../research/UPSTREAM_LICENSES.md) and [draft notices](../../research/THIRD_PARTY_NOTICES.draft.md) before incorporating any code. This design requires none of these examples at runtime.

| Source | Idea to evaluate | Limitation |
|---|---|---|
| [go-microgpt](https://github.com/KEINOS/go-microgpt) | Readable Go training loop | Scalar operations cannot establish tensor throughput. |
| [micrograd](https://github.com/karpathy/micrograd) | Independent gradient comparisons | Also test full tensor shapes, masks and reductions. |
| [minbpe](https://github.com/karpathy/minbpe) | Byte vocabulary and explicit special tokens | C5 defines its own tie-breaking and fixtures. |
| [llm.c](https://github.com/karpathy/llm.c) | Debug-state fixtures and optimizer trajectories | Validate tensor layout before comparing values. |
| [nanochat](https://github.com/karpathy/nanochat) | Separate training, evaluation and generation stages | Cross-tokenizer comparisons need a common denominator and masking policy. |
| [autoresearch](https://github.com/karpathy/autoresearch) | Frozen evaluation target with a bounded trial | Future search may vary approved CLI settings only. |
| [tinygrad](https://github.com/tinygrad/tinygrad) | Compact backend boundary | Keep the native runtime and storage formats independent. |

[Independent cells](../../../lanes/codex/plan/ROOTLESS_CELLS.md) and [optional providers](ADR_018_EXTERNAL_PROVIDERS.md) have their own unresolved research questions. Neither changes the CPU acceptance tests.
