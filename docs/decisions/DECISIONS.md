# OmAI Engine decisions

The project owner approves architecture, phase gates and changes to integration authority. This public record summarizes the decisions behind the [master task plan](../../MASTER_TASK_PLAN.md). A task also needs its own prerequisites, file scope and [contract status](../contracts/CONTRACTS.md).

## Accepted architecture

| Record | Decision |
| --- | --- |
| ADR-001 | Five technical co-leaders can share implementation and review duties. One steward controls shared files at a time. |
| ADR-002 | Git records implementation. Maintainers use TheDelegator for reservations, reviews and recovery. Public contributors use issues and pull requests. |
| ADR-003 | Checkpoint unfinished work. Reconcile activity, edits and ownership before transferring a task. Verify the predecessor's commit before resuming. |
| ADR-004 | Verify the CPU FP32 path first. Isolate GoMLX behind an engine-owned interface and require numerical evidence before enabling acceleration. |
| ADR-005 | Use supported IDE integrations with explicit local consent. Keep connector settings and credentials private. |

## Phase opening and owner decisions

The Phase 0 review opened **G0** for eligible Phase 1 work on 2026-12-18. The public release retains those decisions with the D5 amendment below.

| ID | Approved scope |
| --- | --- |
| D1 | Approve the native MVP scope and proposed five-IDE ownership map. Activation requires GOV-01a integration and verification. |
| D2 | Antigravity holds shared stewardship for GOV-01a, GOV-01b and CON-01. |
| D3 | Open Phase 1 with Go 1.27.5 as the approved Windows toolchain. |
| D4 | Keep Antigravity, Claude Code, Codex, DeepSeek and WorkBuddy as distinct identities. Under V2, DeepSeek covers reference fixtures, validation, storage, leases, end-to-end tests, offline checks and benchmarks. Exclude every author and substitute from approving their own work. |
| D5 | The owner superseded the original module spelling for public release. Use `github.com/uset82/Omai_Engine` for the repository, Go module and imports. |
| D6 | Use the [Apache License 2.0](../../LICENSE) for OmAI Engine. Third-party components retain their own terms. |
| D7 | Antigravity may integrate independently accepted, tested internal deliveries at the exact reviewed SHA using `--no-ff`. Check ancestry, file ownership and portability. Roll back a merge with `git revert -m 1 <merge-sha>`. |
| D10 | Maintain coordination and failover tooling in the separate TheDelegator project. |
| D11 | Accept the split integrations for REA-720 and the planning tools, and the return of the recovered architecture scope. Normal ownership checks still apply. |

Only the repository owner has direct GitHub write access at launch. D7 governs internal integration. Contributors can [submit a pull request](../../CONTRIBUTING.md) from a fork.

## Remaining gates

- **V2** requires independent review of GOV-01a, integration and a live check across all five identities. G0 alone does not activate new file ownership.
- **Phases 1–3** cover foundations, data and models, then training, inference and the CLI. Follow the task gates through G-MVP. GPU runtime approval is separate under D8.
- **Phase 4** requires the verified native CLI milestone G-MVP and Flutter approval D9 before Studio implementation.
- **Phase 5** covers separately authorized extensions. W5 opens only the selected extensions. External providers remain optional. D12a covers architecture. Execution requires G-MVP and the applicable D12b–f approvals for dependencies, model files, installation, resources and production scope.

## Proposed architecture (ADR-006 to ADR-017)

The following architecture records were added in GOV-01b in `Proposed` state and await owner approval:

| Record | Proposed decision |
| --- | --- |
| ADR-006 | Five-contributor lane allocation with package-granular ownership, single shared steward, and independent review rules (D4). |
| ADR-007 | Model-program compute boundary (`TrainStep`, `EvalLoss`, `NextTokenLogits`, host tensor import/export) with host-side determinism in Go. |
| ADR-008 | Exact GoMLX CPU pins (`gomlx v0.28.11`, `compute v0.1.9`, pure-Go `go` backend), no fork, and separate ADR/parity gate for experimental CUDA. |
| ADR-009 | Include `bigram_lm` baseline architecture alongside the causal transformer for analytic conditional-entropy end-to-end verification. |
| ADR-010 | Engine-owned non-executable persistence formats (`omai_safetensors.v1` float32, JSON manifests with SHA-256, raw little-endian token shards, atomic directory publish). |
| ADR-011 | Deterministic byte-level BPE (`unicode_class_split.v1`, `lowest_pair_ids.v1`, train-split-only fitting, literal special tokens encoded as bytes). |
| ADR-012 | Machine-local single-owner resource leases (`resource_lease.v1`) for `gpu0` and `cpu-bench` with liveness-based staleness and no nested acquisition. |
| ADR-013 | Independent PyTorch CPU reference fixtures (`REF-01`, `REF-02`) with committed generators and float64 central finite differences; Go tests need no Python at runtime. |
| ADR-014 | Go 1.27.5 (`CGO_ENABLED=0`), standard library outside `internal/compute/gomlx/**`, single dependency writer for `go.mod`/`go.sum`, Python for fixtures only, Flutter deferred to Phase 4. |
| ADR-015 | Phase-aware context guard (`OPEN_PHASE` in `VRF-01`) keeping Go and Flutter boundaries machine-checked against recorded decisions. |
| ADR-016 | Exact-SHA `--no-ff` integration in dependency order, full post-merge verification, and `git revert -m 1` rollback on failure. |
| ADR-017 | Windows 11 native first, external default data root (`%USERPROFILE%\OmAI`), and amended D5 Go module path `github.com/uset82/Omai_Engine`. |

The architecture proposals beyond ADR-005 remain in Proposed state and subject to independent review and owner approval.
