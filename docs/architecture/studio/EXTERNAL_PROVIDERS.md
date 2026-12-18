# OmAI Studio · Optional local adapters

**X-09 companion · design proposal · 2026-12-18**

This workflow remains unavailable until the native MVP, the external-provider decisions, the bounded pilot, independent reproduction and the [CLI extension](../../../lanes/antigravity/X-09/CLI_EXTENSION_PROPOSAL.md) are verified. Desktop implementation also requires Phase 4 approval under D9. The [native workflow](UX_CONTRACT.md) must remain usable without provider packages.

## Thirteen proposed interactions

1. **Choose a workflow.** Default to native training. Label the optional path **External adapter** throughout. Explain the dependency on a specific local base model.
2. **Check capability.** Read availability, environment digest, operations and qualification from the CLI. Keep disabled entries visible with the reason. Never launch Python from Studio.
3. **Choose a local base.** Require a verified immutable revision and complete file hashes. An unresolved catalog disables selection. No automatic downloads.
4. **Select authorized data.** Show dataset origin, consent and split counts. The proposed pilot uses only the [fixed synthetic fixture](../../research/unsloth/PILOT_FIXTURE_SPEC.md).
5. **Review the plan.** Bind the stated provider and tokenizer to the base. Display rank, target modules, precision, batch size and resource limits. Prevent unsupported choices.
6. **Inspect capacity.** Distinguish estimates from current probe results. The proposed pilot has a 4,096 MiB GPU cap with 5,120 MiB free required, 8,192 MiB host cap plus 4,096 MiB headroom, 50 GB disk reserve and one heavy operation. It stops at 20 steps or 600 seconds, whichever occurs first.
7. **Confirm readiness.** Show provider qualification, applicable approvals, license information and platform constraints. Warn that cancellation before publication discards progress. Keep launch disabled on missing evidence.
8. **Start explicitly.** Submit the plan through the Go CLI. Use bounded JSON Lines and the same redaction policy as native Studio.
9. **Monitor.** Show provider, base revision, run and adapter IDs, step count, supervised tokens, loss, gradient norm, memory and both clocks. When deriving tokens per second use tokens for the interval multiplied by 1,000 and divided by positive elapsed training milliseconds.
10. **Cancel.** Confirm the loss of uncommitted progress. Wait for the CLI outcome. Exit 130 before publication means no adapter and no resume. If atomic publication won the race, show success. Report cleanup uncertainty separately.
11. **Compare.** Draw paired validation metrics only from matching manifest entries, including model, data, tokenizer and masking. Keep held-out test measurements separate. Never compare unlike token denominators.
12. **Inspect and generate.** Expose adapter ID, environment, base and manifest digests, reload evidence and local availability. Generate only through the recorded provider. Treat determinism as provider-specific.
13. **Recover.** Explain missing files, integrity errors, mismatched pins, resource shortages and worker failures individually. On restart refresh the adapter catalog through the CLI. Preserve unknown status until the host confirms publication. Never retry by silently changing provider.

## Proposed data sources

| Workflow Step / UI Element | CLI Command (`--json`) | Schema & Fields Used | Contract Status |
|---|---|---|---|
| **Step 1:** Native vs. External entry | None (routing) + `omai probe --json` | `device_probe.v1` | Native `C16 v1 (PROPOSED)` |
| **Step 2 & 7:** Provider availability, qualification, env digest | `omai adapter providers [--provider P] --json` | `adapter_providers.v1`: `provider`, `available`, `qualified`, `qualification_ref`, `environment_sha256`, `operations`, `unavailable_reason`, `remediation` | `PROPOSED (cli_provider.v1)` |
| **Step 3:** Local base-model selector | `omai adapter base-models list --json` *(proposed)* | Local pinned `plan.base.repository`, `plan.base.revision`, `plan.base.files[]`, `plan.tokenizer.files[]`, `plan.tokenizer.template_sha256`, `plan.tokenizer.renderer_sha256` | **`UNRESOLVED — PROPOSED CLI ADDITION`** |
| **Step 4:** Authorized dataset picker | `omai dataset list --json` / `omai dataset show --dataset ID --json` | `dataset_manifest.v1` (`C4`) / pilot `fixed_fixture.v1` metadata | `dataset show` `C16 v1` · `dataset list` `PROPOSED (CON-01)` |
| **Step 5–6:** Hardware headroom & preflight | `omai probe --json` + `omai adapter preflight --provider P --config FILE --json` *(proposed)* | `device_probe.v1` (`available_ram_mb`, `available_vram_mb`, `free_disk_mb`) + estimated VRAM/RAM/disk bytes & lease availability | `probe` `C16 v1` · `adapter preflight` **`UNRESOLVED — PROPOSED CLI ADDITION`** |
| **Step 8–10:** Launch, live monitor & cancel | `omai adapter train --provider unsloth\|peft --config FILE --json` | `adapter_event.v1` (`adapter_run_started`, `adapter_step_completed`, `adapter_run_completed` with `reload_probe_verified`, `adapter_run_cancelled` with `adapter_published: false`, `adapter_run_failed`) + `adapter_train_result.v1` | `PROPOSED (cli_provider.v1)` · Windows Studio→CLI graceful cancel delivery **`UNRESOLVED — DESIGN REQUIRED BEFORE STU-01`** |
| **Step 11:** Matched validation baseline vs. adapted comparison | `omai adapter show --adapter ID --json` | `adapter_manifest.v1`: `validation.base`, `validation.adapted` (only when `supervised_tokens` match on `plan.dataset.splits.validation.sha256`) | `PROPOSED (cli_provider.v1 / C18)` |
| **Step 11:** Separate held-out evaluation | `omai adapter eval --adapter ID --split validation\|test --json` | Strict `C18` `adapter_eval.v1` (`run_id`, `adapter_id`, `manifest_sha256`, `environment_sha256`, `provider`, `split`, `split_sha256`, `supervised_tokens`, `sum_nats`, `cross_entropy_nats`) | `PROPOSED (cli_provider.v1 / C18)` |
| **Step 12:** Adapter catalog & detail | `omai adapter list --json` / `omai adapter show --adapter ID --json` | `adapter_list.v1` / `adapter_manifest.v1` (`C18`: `plan.provider.name`, `plan.base.repository`/`revision`, `files[]`) + `base_model_present` | `PROPOSED (cli_provider.v1)` |
| **Step 12:** Adapter generation | `omai adapter generate --adapter ID (--prompt TEXT \| --prompt-file FILE) [--max-new-tokens N] --json` | `adapter_generate_result.v1`: `output_text`, `output_token_ids`, `stop_reason`, `provider`, `base_repository`, `base_revision`, `deterministic_scope`, `elapsed_wall_ms` | `PROPOSED (cli_provider.v1)` |
| **Step 13:** Error & remediation cards | Any `omai adapter ... --json` non-zero exit | `error_envelope.v2` (`code`, `message`, `retryable`, `details`) + exit codes `1, 2, 3, 4, 5, 6, 7, 130` | `PROPOSED (cli_provider.v1)` |

## Desktop review criteria

Apply the [native keyboard and accessibility requirements](UX_CONTRACT.md). Give cancellation and error dialogs a safe default, return focus after dismissal and announce state changes. Test offline launch, absent qualification, invalid pins, interruption before and after commit, stale environments and a failed reload probe. Keep adapters outside native resume, bundle import and export. Base discovery, preflight estimates and any unresolved schema fields need reviewed contracts before their controls can be enabled.
