# Contract status and review guide

The [v1 proposal](../architecture/engine/CONTRACTS_V1_PROPOSAL.md) contains the field layouts, Go interfaces and failure rules. CON-01 reconciled native sections C0 through C16 across producers, consumers, and Studio CLI requirements. Following independent review acceptance, the project owner formally approved C0 through C16 (and accepted ADR-006 through ADR-017) on 2026-12-19 while keeping C17 pending investigation, C18 separate, and D8, D9, and D12 independently gated. The [engineering guide](../architecture/engine/MASTER_TASK_PLAN.md) describes how to validate the implementation.

## Review scope

| Sections | State | Producers and consumers |
|---|---|---|
| [C0](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c0), [C1](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c1), [C2](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c2) | Approved (CON-01, 2026-12-19) | All packages share encoding rules, import boundaries and host tensor types. [D5](../decisions/DECISIONS.md) sets the Go module to `github.com/uset82/Omai_Engine`. |
| [C3](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c3) | Approved (CON-01, 2026-12-19) | Storage validates paths, reserves space and publishes artifacts for every writer. |
| [C4](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c4), [C5](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c5), [C6](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c6) | Approved (CON-01, 2026-12-19) | Import, tokenizer and shard writers supply training, evaluation, registry and inference. |
| [C7](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c7), [C8](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c8) | Approved (CON-01, 2026-12-19) | Model definitions and compute programs exchange parameters and optimizer state with training, checkpointing, evaluation and inference. |
| [C9](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c9) | Approved (CON-01, 2026-12-19) | The CLI and local test harnesses share one resource lease protocol per machine. |
| [C10](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c10), [C11](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c11), [C12](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c12) | Approved (CON-01, 2026-12-19) | Training commits a step with its cursor, records events and persists the state required to resume. CLI and future Studio consume events. |
| [C13](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c13), [C14](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c14) | Approved (CON-01, 2026-12-19) | Evaluation and generation consume explicit model and tokenizer identities and return metrics or generated tokens. |
| [C15](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c15), [C16](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c16) | Approved (CON-01, 2026-12-19) | The registry validates native bundles. The CLI composes these modules and defines the process boundary for [Studio](../architecture/studio/UX_CONTRACT.md). |
| [C17](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c17) | Pending investigation | OmTrek adapters require verified specifications and human authorization. The local engine remains usable without a peer. |
| [C18](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c18) | Proposed separately | Optional worker and adapter format. [ADR-018](../architecture/engine/ADR_018_EXTERNAL_PROVIDERS.md) and [provider CLI design](../../lanes/antigravity/X-09/CLI_EXTENSION_PROPOSAL.md) need independent review. |

## What to check before freezing v1

[CON-01](../../MASTER_TASK_PLAN.md#t-con-01) covers C0 through C16. Record the exact section and the affected readers and writers in each review. Resolve every section through acceptance or explicit deferral with a documented decision. C17 and C18 remain separate.

- Check strict JSON round trips, missing and unknown fields, duplicate identities, unknown versions, non-finite values and the exact stored bytes used for hashes.
- Confirm preprocessing choices against fixtures. C4 preserves Unicode code points after UTF-8 validation, leading BOM removal and line-ending conversion. C5 fits on training text only. Require the same tokenizer digest at evaluation and inference.
- Verify parameter names, shape order, tie rules, AdamW slot identities and the C12 three-run resume test. Optimizer state uses the restricted safetensors profile. Reject executable deserialization.
- Check that `training_event.v1` and `error_envelope.v1` remain parseable when a run fails, cancels or falls back. Keep logs off JSON stdout. Exclude raw text, credentials and machine-specific paths from diagnostics.
- Reconcile any differences between illustrative fields, CLI options and the producer's actual output before acceptance. Include an independent reader test for each persisted format.

## After a contract is frozen

A breaking change needs a new version, a written compatibility and migration decision, tests for both supported versions or explicit rejection, and a review covering each affected consumer. Preserve earlier evidence and document any conversion that changes precision or provenance. A successful test does not by itself approve a schema, release a dependency or authorize execution.

## CON-01 reconciliations (Owner Approved 2026-12-19)

All native sections C0 through C16 were cross-checked against `CONTRACTS_V1_PROPOSAL.md`, Studio UX requirements, GoMLX feasibility findings, and synthetic fixtures; C17 stays pending investigation and C18 stays separate:

- **C0 & C1:** Enforce `run_id` length `<= 49` so derived `ckpt_` IDs fit the 64-character rule; reject `NaN`/`Inf` on decode and encode; include `internal/testutil`, `internal/train/data`, and downward `internal/inference -> model` in the acyclic 17-package Go import graph under amended D5 (`github.com/uset82/Omai_Engine`).
- **C2 & C8:** Add overflow-checked `HostTensor.Validate()`, `Batch.Validate()`, strict `int64` `OptimizerState.Step`, deterministic all-`IgnoreIndex` behavior (`EvalLoss` returns zero; `TrainStep` returns solely `ErrShapeMismatch` mapped to `invalid_argument`, exit `3`), finite `NextTokenLogits` of length `vocab_size`, and selective weight-decay / non-finite rollback invariants.
- **C3, C4, C5 & C6:** Document 50 GiB disk reserve bytes and exported storage errors; add `AllowEmptySplits` to `dataset.ImportOptions` and lexicographical `raw_content_sha256` ordering; confirm `uint32` token shards at `vocab_size = 65536` and define `token_shard_set.v1`.
- **C7 & C9:** Confirm all four preset parameter counts (`6,864`, `67,081`, `1,328,256`, `5,836,032`) and `model_init_result.v1`; clarify that `threads: 0` uses all logical CPUs and requires `cpu-bench`, and document the `internal/lease` Go API (`Acquire`, `Release`, `Status`, `ErrLeaseUnavailable`, `ErrNestedLease`).
- **C10, C11 & C12:** Reject zero-window shards before step 1 with `split_too_small` (distinct from corrupt-shard `dataset_invalid`); emit `run_cancelled` with `step: 0` and empty `checkpoint_id` on pre-step-1 cancel; add optional `run_started.resume` metadata; keep `model_config` and `lr_schedule.total_steps` frozen even under `--force-config-change`; validate `latest` with `storage.WithinRoot`.
- **C13, C14 & C15:** Guard `eval_report.v1` deterministically (`split_too_small` when `windows == 0`; `dataset_invalid` when `windows > 0` with zero evaluated tokens or bytes) and verify the normative worked vector within `1e-12`; bound `sample` parameters (`temperature > 0`, `top_k >= 0`, `0 < top_p <= 1`, `invalid_argument` on CLI flags and `invalid_config` on JSON requests); require `registry import` to reject unlisted files, optimizer state, symlinks, and absolute paths.
- **C16 (`cli_bridge.v1`):** Add Studio read/list subcommands (`dataset list`, `tokenizer list/show`, `model presets`, `run list/show`) with strict `C0` §2 decoding and explicit `snake_case` field lists for all eight wrapper schemas — aligning `dataset_list.v1` verbatim with C4 (`units_total`, per-split `splits.{train,validation,test}.{units,bytes}`, `raw_content_sha256`, `manifest_sha256`) and `tokenizer_list.v1` verbatim with C5 (`algorithm`, `vocab_size`, `num_merges`, `special_tokens`, `fitted_on`, `model_sha256`, `created_at_utc`), alongside `token_shard_set.v1`, `model_presets.v1`, `model_init_result.v1`, `run_list.v1`, `run_summary.v1`, and `cli_control.v1` — align flags with C4/C5/C12/C13/C14 and Studio UX requirements, and define pure-stdlib `--control-stdin` (`cli_control.v1` cancel / stdin EOF; malformed frames emit `invalid_control_frame` warning and never execute).
