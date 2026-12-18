# OmAI Engine project rules

These rules apply to people, IDEs, models and automation. Start with [Contributing](CONTRIBUTING.md) and the [master task plan](MASTER_TASK_PLAN.md).

## R01 — Scope and workspace

Use **one project folder per device**. Reuse the existing `Omai_Engine` checkout. Never create sibling clones, worktrees, exports, backups or scratch directories. Maintainer-managed worktrees belong inside the project root and stay out of Git. Create source directories only for agreed deliverables.

For isolated checks, use a unique directory under the system temporary directory. Verify its resolved location and remove only the files the check created, including on failure. Preserve unfamiliar files and other contributors' edits.

## R02 — Architecture

Keep training and inference local and usable offline. Put GoMLX behind the engine's compute interface. Verify the CPU CLI before building Studio. Require explicit human authorization and verified contracts for OmTrek integration. Missing capabilities must return clear errors.

## R03 — Data and privacy

Use synthetic or authorized inputs. Keep private data, credentials, machine paths, model weights, checkpoints and coordination records out of commits, logs, issues and AI prompts. Check paths, sizes and schemas before reading artifacts. Never execute dataset or checkpoint contents. See [Security](SECURITY.md).

## R04 — Reproducible results

Record input hashes, split boundaries, seed, backend, precision and parameters. Keep evaluation data out of training. For numerical changes, verify against a small reference, document tolerances and report observed errors. Label estimates separately from measurements.

## R05 — Resource limits

Start with bounded CPU checks. Before an experiment, check memory and storage, keep at least 50 GB free on the project volume unless the owner approves a different reserve, and set stop limits. GPU use, paid compute, large downloads and distributed runs require their own approved budgets.

## R06 — Dependencies

Record the upstream source, pinned version, license and notices before including third-party material. Check dataset and model terms separately. Review new dependencies before installation. Respect access controls and redistribution limits.

## R07 — Verification

Run the [public checks](README.md#run-the-public-checks) and task-specific tests. Report the exact commit, commands, outcomes and untested scope. Include failure and recovery cases where relevant. Rerun affected checks after changes.

## R08 — Coordination

Agree on the task ID and file scope in the issue. Maintainers reconcile public work with TheDelegator. Git records what has landed. Keep task progress in the existing plan and leave generated checkboxes to the coordinator.

## R09 — Concurrent work

Only one writer may own a given scope at a time. Offline, continue only within an existing reservation. When reconnecting, check for new commits and conflicting assignments before integration. Silence does not release a task. Confirm handoff and inspect the predecessor's commit and remaining work before taking over.

## R10 — Contracts and review

Check [contract status](docs/contracts/CONTRACTS.md) before implementing a shared interface. Obtain approval first. Propose breaking changes with a version and migration path. A reviewer must be independent of all authors, including substitutes. The [decision record](docs/decisions/DECISIONS.md) defines integration authority and phase gates.
