# Contract status and review guide

The [v1 proposal](../architecture/engine/CONTRACTS_V1_PROPOSAL.md) contains the field layouts, Go interfaces and failure rules. GOV-01b places native sections C0 through C16 under review for CON-01. Schema identifiers in examples carry no stability guarantee until review and explicit owner approval. The [engineering guide](../architecture/engine/MASTER_TASK_PLAN.md) describes how to validate the implementation.

## Review scope

| Sections | State | Producers and consumers |
|---|---|---|
| [C0](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c0), [C1](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c1), [C2](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c2) | Under review | All packages share encoding rules, import boundaries and host tensor types. [D5](../decisions/DECISIONS.md) sets the Go module to `github.com/uset82/Omai_Engine`. |
| [C3](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c3) | Under review | Storage validates paths, reserves space and publishes artifacts for every writer. |
| [C4](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c4), [C5](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c5), [C6](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c6) | Under review | Import, tokenizer and shard writers supply training, evaluation, registry and inference. |
| [C7](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c7), [C8](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c8) | Under review | Model definitions and compute programs exchange parameters and optimizer state with training, checkpointing, evaluation and inference. |
| [C9](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c9) | Under review | The CLI and local test harnesses share one resource lease protocol per machine. |
| [C10](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c10), [C11](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c11), [C12](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c12) | Under review | Training commits a step with its cursor, records events and persists the state required to resume. CLI and future Studio consume events. |
| [C13](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c13), [C14](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c14) | Under review | Evaluation and generation consume explicit model and tokenizer identities and return metrics or generated tokens. |
| [C15](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c15), [C16](../architecture/engine/CONTRACTS_V1_PROPOSAL.md#c16) | Under review | The registry validates native bundles. The CLI composes these modules and defines the process boundary for [Studio](../architecture/studio/UX_CONTRACT.md). |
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
