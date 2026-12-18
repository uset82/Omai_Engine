# X-09 · Optional provider CLI extension

**Proposed C16 extension · cli_provider.v1 · 2026-12-18**

This document describes candidate commands. The native Go/GoMLX CLI and its v1 output stay independent of Python. External-provider work requires G-MVP, the native acceptance and benchmark evidence, the applicable D12 decisions, reviewed ADR-018, C18 and C16 extension contracts, a successful X-08 pilot and independent X-10 reproduction. Provider qualification applies only to the reviewed version, artifact and environment. [Studio support](../../../docs/architecture/studio/EXTERNAL_PROVIDERS.md) has its own approval.

## Candidate syntax

```text
omai adapter providers [--provider unsloth|peft] [--json]
omai adapter train --provider unsloth|peft --config FILE [--json]
omai adapter eval --adapter ID --split validation|test [--json]
omai adapter generate --adapter ID (--prompt TEXT | --prompt-file FILE) [--max-new-tokens N] [--json]
omai adapter list [--json]
omai adapter show --adapter ID [--json]
```

The last two commands are proposed read-only additions. Separate base discovery and plan preflight still need contracts. Training requires an explicit matching provider. Evaluation and generation use the stored provider, worker digest and environment digest. Reject unrecognized arguments and unsupported native flags. Never auto-select an alternative.

## Host validation and isolation

1. Check the strict configuration, ID grammar, finite values, resource limits and path policy before spawning a process. Reject unknown fields, executable paths, plugins, hooks, traversal, symlinks, junctions, reparse points, network shares and device paths.
2. Resolve the interpreter and worker from trusted local configuration. Verify all base files, tokenizer files, template, renderer, environment and worker digests. No command provisions missing artifacts.
3. Enforce outbound denial for the entire worker process tree and isolate temporary files and caches for every invocation. Refuse launch when enforcement cannot be verified. Pass an explicit argument vector and minimal environment with no inherited credentials. See the [offline verification proposal](../../../docs/research/unsloth/OFFLINE_BEHAVIOR.md).
4. Permit only metadata discovery during a five-second capability probe. It needs neither model weights nor a GPU context. For timed CUDA work the host acquires `cpu-bench` followed by `gpu0`, prohibits nested acquisition and releases in reverse order after verified process-tree exit.
5. Bound private C18 frames to 65,536 bytes per line, depth 16 and 1,024 frames per operation. Require strict schema, increasing sequence, matching request, run, provider and operation, and exactly one terminal outcome. Limit and redact diagnostics. Keep worker frames and verification probes private.
6. Store only validated `peft_lora.v1` adapters under `registry/adapters/<adapter_id>/`. Verify byte sizes, SHA-256, containment, safetensors header bounds, shapes and finite values. Permit `adapter_config.json`, `adapter_model.safetensors` and `adapter_manifest.json`. Reject pickle and executable content. Publish with an atomic directory rename. Native checkpoint and bundle loaders reject these directories.

The candidate pilot uses the [RSH-02 resource envelope](../../../docs/research/unsloth/RSH_02_COMPATIBILITY.md). An absent provider, unapproved environment or failed isolation check disables the operation without affecting native commands.

## Cancellation and publication

Start a two-second cleanup watchdog before attempting to write a nonblocking cancellation frame. Manage the full worker tree, including descendants, with an OS-enforced boundary. Terminate the tree on expiry and verify exit. User cancellation before atomic rename discards staging, returns 130 and offers no resume. An already committed publication stands and returns success. A deadline or unverified cleanup is a failure. Do not issue a new operation against resources with uncertain cleanup.

## Public results

Use LF-delimited UTF-8 JSON on stdout in JSON mode and sanitized diagnostics on stderr. Keep native `error_envelope.v1` unchanged. Use the proposed `error_envelope.v2` for adapter errors, with `code`, `message`, `retryable` and `details` inside `error`. Translate provider-related C18 `backend_unavailable` into `provider_unavailable`. Keep hardware errors separate.

Example unavailable provider response

```json
{
  "schema_version": "adapter_providers.v1",
  "probed_at_utc": "2026-12-18T00:00:00Z",
  "providers": [
    {
      "provider": "peft",
      "available": false,
      "qualified": false,
      "qualification_ref": "",
      "protocols": [],
      "artifacts": [],
      "operations": [],
      "environment_sha256": "",
      "unavailable_reason": "not_qualified",
      "remediation": "Provider requires independent X-10 qualification and local allowlisted installation."
    }
  ]
}
```

| Schema | Required meaning |
|---|---|
| `adapter_event.v1` | Separate event stream with run ID, adapter ID, provider, sequence and UTC time. Report start, completed steps, completion, cancellation or failure. Include step loss in nats, supervised tokens, gradient norm, both clocks and memory. |
| `adapter_train_result.v1` | IDs, provider, relative manifest path and SHA-256, completed steps, training and wall times, reload verification and `resumable=false`. |
| `adapter_eval.v1` | Exact C18 result containing run and adapter IDs, manifest and environment digests, provider, split and split digest, supervised token count, sum in nats and cross-entropy. Additional display metadata requires a new versioned wrapper. |
| `adapter_generate_result.v1` | Run and adapter IDs, provider, base repository and revision, output text and token IDs, stop reason, wall time and `provider_best_effort` determinism scope. |
| `adapter_list.v1` and `adapter_manifest.v1` | Catalog entries bind adapter identity to the base, provider, dtype, creation time, manifest digest and local presence. Detail returns the validated C18 manifest. |

## Error mapping

| `C18` Worker / Host Condition | `error_envelope.v2` `error.code` | Exit Code | `retryable`  |
|---|---|---|--- |
| Unknown CLI flag, invalid `--provider`, invalid flag combo | `invalid_argument` | `2` | `false`  |
| Invalid adapter config, unknown JSON field, unauthorized executable field, over-pilot cap | `invalid_config` | `3` | `false`  |
| Traversal (`..`), symlink/junction/reparse, UNC/device path outside approved root | `path_outside_root` | `3` | `false`  |
| Available RAM/VRAM below caps or worker OOM | `out_of_memory` | `4` | `false`  |
| Free disk `< 50 GB` reserve (`R05`) | `insufficient_disk` | `4` | `false`  |
| `cpu-bench` or `gpu0` lease busy or `OMAI_LEASE_HELD` nested acquire | `lease_unavailable` | `4` | `true` (unless `details.reason == "nested"`)  |
| Missing/unqualified/disabled provider or unavailable installation / env digest mismatch | `provider_unavailable`  | `5` | `false`  |
| CUDA device unavailable for GPU-only provider profile | `device_unavailable` | `5` | `false`  |
| Non-finite loss or gradient reported by worker | `non_finite` | `6` | `false`  |
| Hash mismatch, corrupt safetensors, `.bin`/pickle rejected, bad manifest profile | `adapter_corrupt` *(additive)* | `7` | `false`  |
| Missing local base model, revision/tokenizer/chat-template/provider mismatch | `adapter_incompatible` *(additive)* | `7` | `false`  |
| User `SIGINT` / `CTRL_BREAK_EVENT` cancellation | `cancelled` | `130` | `false`  |
| Malformed JSON frame, frame `> 65,536` bytes, depth `> 16`, `> 1,024` frames, non-monotonic `seq`, missing terminal frame, unexpected worker crash | `worker_protocol` *(additive)* | `1` | `false`  |
| Capabilities `> 5 s`, op wall time `> max_wall_seconds`, or process-tree cleanup failure | `worker_timeout` *(additive)* | `1` | `false`  |

## Acceptance evidence required

Test successful and rejected inputs against the reviewed schemas, including malformed, truncated and oversized frames, a blocked cancel write, descendant cleanup, both sides of the publication race, lease release and digest mismatch. Prove isolation during discovery and execution. Compare reloaded results independently, check that no secrets or worker frames enter logs, and rerun the complete native CLI regression suite without any provider installed.
