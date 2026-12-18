# OmAI Studio · Native desktop workflow

**STU-00 · design proposal · 2026-12-18**

Flutter implementation depends on a verified native CLI, G-MVP and the Phase 4 decision D9. This proposal describes the intended interface for contract review. Each screen depends on a documented command and schema. Unresolved commands remain unavailable until the CLI contract covers them.

## Offline desktop boundary

Studio would launch the local Go CLI directly with an argument array, read its versioned `--json` output and keep diagnostics separate. The engine owns file validation, tokenization, training, checkpoint integrity, locks and hardware policy. Studio has no direct access to engine storage or the optional Python worker. Keep credentials, prompts, generated samples and corpus text out of diagnostics. Network integrations are outside this workflow.

## Guided workflow

1. Probe hardware. Display the requested and active backend, current headroom and any fallback. Require explicit consent before changing devices. Reserve 50 GB of free disk space.
2. Import approved local text or JSONL. Explain consent, splitting and exclusions before submission. Show counts and hashes for train, validation and test, with errors linked to the relevant input.
3. Fit the tokenizer on the training split. Show byte-level and BPE settings, vocabulary and provenance. Materialize each split with the same verified tokenizer.
4. Select a model preset or configuration and inspect the engine's parameter count. Display the effective training budget and disable launch on inconsistent dimensions or missing policy evidence.
5. Start a bounded run. Keep step progress, loss, elapsed compute time, wall time, warnings and checkpoint status visible. Offer cancellation and only eligible resume options.
6. Evaluate against the selected held-out split. Bind results to the checkpoint, tokenizer, split digest and evaluation scope. Warn on incomparable reports.
7. Generate locally. Keep greedy and seeded sampling controls distinct. Present the actual stop reason and determinism scope.
8. Export, inspect or import a native weights-only bundle after integrity checks. [External adapters](EXTERNAL_PROVIDERS.md) have a separate lifecycle.

## Proposed CLI mapping

| Studio Screen | User Action | `omai` CLI Invocation | JSON Schema Consumed | Fields Rendered in UI | Contract Status |
|---|---|---|---|---|---|
| **1. Home / System Preflight** | Refresh hardware & disk check | `omai probe [--device cpu\|cuda] --json` | `device_probe.v1` (`C8`) | `requested_device`, `active_device`, `backend_name`, `backend_version`, `fallback_active`, `fallback_reason`, `verified_execution`, `supported_dtypes`, `cpu_model`, `logical_cpus`, `total_ram_mb`, `available_ram_mb`, `gpu_name`, `gpu_driver_version`, `gpu_compute_capability`, `total_vram_mb`, `available_vram_mb`, `free_disk_mb`, `probed_at_utc` | Proposed C16 v1 |
| **2. Datasets — List** | Populate dataset catalog | `omai dataset list --json` | `dataset_list.v1` | `datasets[]`: `dataset_id`, `origin_type`, `units_total`, `created_at_utc`, split summaries | `UNRESOLVED — PROPOSED C16 ADDITION (CON-01)` |
| **2. Datasets — Import** | Import authorized local text/JSONL | `omai dataset import --root DIR --input PATH --format text\|jsonl [--jsonl-field F] [--unit U] [--split r1,r2,r3] [--id ID] [--origin-type T] [--license-or-consent S] [--allow-empty-splits] --json` | `dataset_manifest.v1` (`C4`) | `dataset_id`, `created_at_utc`, `source.*`, `import.*`, `raw_content_sha256`, `stats.*`, `splits.{train,validation,test}.{units,bytes,sha256}` | Base command `C16 v1` · provenance/empty-split flags `PROPOSED (CON-01)` |
| **2. Datasets — Detail** | Inspect dataset manifest & hashes | `omai dataset show --dataset ID --json` | `dataset_manifest.v1` (`C4`) | Same as Import result (full read-only manifest) | Proposed C16 v1 |
| **3. Tokenizers — List / Show** | Populate tokenizer picker & detail | `omai tokenizer list --json` / `omai tokenizer show --tokenizer ID --json` | `tokenizer_list.v1` / `tokenizer_manifest.v1` (`C5`) | `tokenizer_id`, `algorithm`, `vocab_size`, `num_merges`, `special_tokens`, `fitted_on`, `model_sha256`, `created_at_utc` | `UNRESOLVED — PROPOSED C16 ADDITION (CON-01)` |
| **3. Tokenizers — Train** | Fit byte-level (`259`) or BPE tokenizer on `train` split | `omai tokenizer train --dataset ID --vocab-size N [--byte-level] [--id ID] --json` *(pass `--vocab-size 259 --byte-level` for `C5` byte-level baseline)* | `tokenizer_manifest.v1` (`C5`) | `tokenizer_id`, `algorithm`, `pretokenizer`, `base_vocab`, `num_merges`, `vocab_size`, `special_tokens`, `model_sha256`, `fitted_on.*` | Proposed C16 v1 *(optional omission of `--vocab-size` with `--byte-level` is `PROPOSED (CON-01)`)* |
| **3. Tokenizers — Tokenize** | Materialize `train`/`validation`/`test` token shards | `omai dataset tokenize --dataset ID --tokenizer ID --json` | `token_shard.v1` (`C6`, per split or wrapper) | `split`, `dtype`, `token_count`, `sha256`, `layout`, `units`, `unit_bytes_total`, `tokenizer_id`, `dataset_id` | Proposed C16 v1 (confirm multi-split JSON wrapper in `CON-01`) |
| **4. Model Config — Presets** | Load preset definitions | `omai model presets --json` | `model_presets.v1` | Preset names (`tiny-test`, `bigram-byte`, `small-1m`, `medium-6m`), architectures, default shapes | `UNRESOLVED — PROPOSED C16 ADDITION (CON-01)` |
| **4. Model Config — Init** | Validate config & compute parameter count | `omai model init (--preset NAME \| --config FILE) --tokenizer ID [--out FILE] --json` | `model_config.v1` (`C7`) + `param_count` | `model_id`, `architecture`, `vocab_size`, `context_length`, `d_model`, `n_layers`, `n_heads`, `d_ff`, `dtype`, `init.*`, `parameter_budget.*`, computed `param_count` | Proposed C16 v1 (confirm `param_count` in JSON output in `CON-01`) |
| **5. Training — Run / Monitor / Resume** | Start or resume bounded run · stream live telemetry | `omai train --dataset ID --tokenizer ID --model-config FILE --train-config FILE [--resume latest\|CKPT] [--force-config-change] [global flags] --json` | `training_event.v1` (`C11`) JSON Lines stream | `run_started`, `step_completed`, `eval_completed`, `checkpoint_saved`, `fallback_activated`, `warning`, `run_completed`, `run_cancelled`, `run_failed` (all fields verbatim per §2) | Base command `C16 v1` · `--force-config-change` `PROPOSED (CON-01)` |
| **5. Training — History / Recovery** | Reopen runs & checkpoints after Studio restart | `omai run list --json` / `omai run show --run ID --json` | `run_list.v1` / `run_summary.v1` + `checkpoint_manifest.v1` (`C12`) | `run_id`, status, `latest` checkpoint, checkpoint list (`checkpoint_id`, `step`, `resume.*`, `lineage.*`), recorded `eval` metrics | `UNRESOLVED — PROPOSED C16 ADDITION (CON-01)` |
| **6. Evaluation** | Evaluate checkpoint on held-out `validation` or `test` | `omai eval --checkpoint REF --dataset ID [--split validation\|test] [--tokenizer ID] [--max-batches N] [global flags] --json` | `eval_report.v1` (`C13`) | `checkpoint_id`, `checkpoint_manifest_sha256`, `dataset_id`, `split`, `split_sha256`, `tokenizer_id`, `windows`, `evaluated_tokens`, `evaluated_bytes`, `cross_entropy_nats`, `perplexity`, `bits_per_byte`, `active_device`, `dtype`, `numerical_tolerance_ref`, `eval_wall_ms`, `created_at_utc` | Base command `C16 v1` · `--tokenizer` & `--max-batches` confirmation requested in `CON-01` |
| **7. Generation Playground** | Run offline local generation | `omai generate --model REF (--prompt TEXT \| --prompt-file FILE) [--strategy greedy\|sample] [--max-new-tokens N] [--temperature X] [--top-k K] [--top-p P] [--seed S] [--stop-on-eos=true\|false] [global flags] --json` | `generate_response.v1` (`C14`) | `model_ref`, `prompt_tokens`, `generated_tokens`, `output_text`, `output_token_ids` (optional inspector), `stop_reason`, `context_truncated`, `tokens_per_sec`, `active_device`, `deterministic`, `sampling` | Base command `C16 v1` · `--strategy`, `--stop-on-eos`, `--prompt-file` `PROPOSED (CON-01)` |
| **8. Registry & Export — Export** | Export weights-only `C15` bundle | `omai export --checkpoint REF [--bundle-id ID] --json` | `model_bundle.v1` (`C15`) | `bundle_id`, `created_at_utc`, `engine_version`, `model_id`, `param_count`, `files[]`, `provenance.*`, `privacy_notice` | Proposed C16 v1 |
| **8. Registry & Export — List / Show / Import** | Browse, inspect, or import offline bundles | `omai registry list --json` / `omai registry show ID --json` / `omai registry import DIR --json` | `model_registry.v1` / `model_bundle.v1` (`C15`) | `bundles[]`: `bundle_id`, `model_id`, `path`, `param_count`, `final_validation_loss`, `created_at_utc`, `tags[]` · full bundle provenance + `privacy_notice` | Proposed C16 v1 |

## Progress, interruption and recovery

Read one UTF-8 JSON record at a time with a 65,536-byte limit. Bound sanitized diagnostic history to 64 KiB in memory. An invalid record makes telemetry unreliable. Show a protocol error and preserve the process exit code. Never fill gaps with fabricated metrics. Distinguish `elapsed_train_ms` from `elapsed_wall_ms`.

The normal sequence is idle, validation, waiting for resources, running and a terminal state. Cancel requests enter a pending state until the engine reports an outcome. A graceful stop should discard the in-flight step and atomically publish the last committed step. Show **Resume** only after receiving a valid checkpoint ID. A deterministic CPU claim requires verification in that mode. Report measured tolerance separately for other modes.

Windows graceful cancellation remains open. Evaluate a targeted shared-console process group or a dedicated CLI control channel before implementing the button. Keep force termination separate and warn about interrupted writes. On restart query the run and registry interfaces. Surface stale or invalid checkpoint warnings, respect busy leases and offer a retry only when the CLI allows it. Treat an interrupted process with unknown status as unresolved.

## Exit handling

Use the exit status with the native `error_envelope.v1` fields `code`, `message`, `retryable` and `details`. Sanitize messages before display.

| Exit Code | Meaning | `C16` `error.code` Values  |
|---|---|--- |
| `0` | Success | *(none)*  |
| `2` | Usage error | `invalid_argument`  |
| `3` | Validation error | `invalid_config`, `path_outside_root`, `unsupported_format`, `dataset_invalid`, `split_too_small`, `tokenizer_invalid`  |
| `4` | Resource error | `out_of_memory`, `insufficient_disk`, `lease_unavailable`  |
| `5` | Device / backend | `backend_unavailable`, `device_unavailable`  |
| `6` | Non-finite math | `non_finite`  |
| `7` | Artifact integrity | `checkpoint_corrupt`, `checkpoint_incompatible`, `bundle_invalid`  |
| `130` | Cancelled | `cancelled`  |
| `1` | Internal / unavailable | `integration_unavailable`, `internal`  |

Focus the first invalid control for usage errors. Show resource headroom for exit 4 and require explicit fallback consent for exit 5. Halt on arithmetic or artifact errors. On exit 130 inspect the checkpoint evidence. Keep unexpected failures separate from cancellations. Diagnostic export includes schema version, exit code and timestamp only after redaction.

## Accessibility and acceptance

Support complete keyboard navigation, visible focus, descriptive accessible names and a predictable tab order. Restore focus after dialogs, announce important state changes without reading every step, and pair color with text. Include cancellation confirmation and a keyboard escape path. Verify high contrast, enlarged text and keyboard-only traversal on the target desktop.

Before implementation, settle missing list and detail commands, consent flags, byte vocabulary defaults, tokenization output, resume metadata and configuration immutability, evaluation lineage, generation flags and graceful cancellation. Exercise every state against verified CLI fixtures, including malformed or oversized output, stale checkpoint pointers, interrupted writes, busy resources, restart and unsupported features.
