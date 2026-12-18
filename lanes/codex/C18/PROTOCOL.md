# C18 · Local adapter worker protocol

**PROPOSED · Phase 0 · for ADR-018 and C16 review**

This draft describes the boundary between the Go host and the optional Python worker. The canonical [contracts](../../../docs/contracts/CONTRACTS.md) remain authoritative. No provider, executable, dependency, GPU run or shared change is approved here.

Read [adapter storage](ADAPTER_MANIFEST.md) and [wire examples and checks](CONFORMANCE.md) alongside this specification. The native CLI must build, train and infer with Python absent. Do not probe Python on a native command.

## 1. Launch and trust

1. Resolve the selected provider (`unsloth` or `peft`) to a separately approved, local installation. Pin the absolute interpreter, worker entry point and environment inventory by digest in host policy. Reject missing, changed or unqualified installs. The standalone pilot can exercise an explicitly authorized candidate. A production CLI requires independent X-10 qualification for that exact provider and environment.
2. Start one fresh supervised process per request, without a shell, injected arguments, user-selected executable, plugin, socket or listener. Use a private working directory, isolated Python mode and dedicated pipes. Limit inherited handles. Restrict child and descendants to approved inputs, private output and private temporary/cache directories. Require outbound network denial. If required isolation or monitoring cannot be enforced, fail closed.
3. Construct an allowlisted environment before imports with required OS/runtime paths, private empty caches, inherited C9 ownership and the explicit offline values in [RSH-02 alignment](RSH_02_ALIGNMENT.md). Exclude ambient overrides, provider credentials, user site, arbitrary loader paths, proxies, tracking and uploads. Use local paths, `local_files_only=True`, `trust_remote_code=False` and `token=None` where supported. Disable experiment reporters, implicit downloads, installation, remote templates and model code. Test denied egress separately from these flags.
4. Pass approved roots as host-controlled process bindings. Within the private job directory, `in/` is read-only. It contains only the operation's authorized inputs. The worker may write `out/` for training. Neither directory is the registry. No path in a wire message selects a local file. The host validates input bytes and the worker rechecks digests before use. Keep credentials, raw prompts, responses, corpus text and private paths out of diagnostics, events, task messages and persistent logs.
5. Drain stdout and stderr concurrently from launch. Stdout is protocol only, including during imports. Route library chatter away from stdout. Discard raw stderr after redaction, retaining at most 16 KiB of allowlisted diagnostic codes per job. Never reflect exception strings or arbitrary child text as a host error.

### Resource ownership

A metadata-only capability query never imports the training stack, initializes CUDA, loads weights or takes a lease. It expires after 5 seconds. For work, the standalone wrapper (X-08) or Go CLI (X-09) is the sole C9 owner. For the timed CUDA pilot, acquire `cpu-bench` then `gpu0`, unwind any partial acquisition, and recheck the budget under lease. Pass `OMAI_LEASE_HELD` to descendants. No nested acquisition or eviction of live holders. Release in reverse order after verified process-tree exit.

On the RTX 2070 require ≥5,120 MiB free VRAM, cap the job at 4,096 MiB VRAM, require ≥12,288 MiB available RAM and cap the process tree at 8,192 MiB RAM. Preserve ≥50 GB free disk after projected writes including caches, staging and export. Only one heavy job runs at a time. Sample throughout, record actual active device, and cancel on shortage. A probe or capability advertisement cannot demonstrate kernel execution.

## 2. Wire rules

Use UTF-8 without BOM, one object followed by LF per frame in binary pipes. Flush each frame. Reject blank lines, CR, truncated final lines, invalid UTF-8, duplicate keys at any depth, unpaired surrogates, trailing data, unknown fields or versions, nulls, wrong types and non-finite numbers. Bound **before** allocating or decoding to 65,536 bytes per frame excluding LF, nesting depth 16 and 1,024 output frames per operation. Integers are unsigned, at most 2^53−1 and never booleans. All fields below are mandatory and exclusive for their variant. JSON object order is immaterial.

Every frame has exactly these common fields plus the direction-specific fields below.

| Field | Values |
|---|---|
| `schema_version` | `worker_frame.v1` |
| `kind` | Host sends `request` or `cancel`. Worker emits `event`, `result` or `error`. |
| `request_id`, `run_id` | C0 lowercase identifiers of 1–64 characters, with `req_` and `run_` prefixes and nonempty suffixes. Use a fresh request ID for every process. A probe and its operation may share a run. |
| `op` | `capabilities`, `train`, `eval` or `generate` |
| `provider` | `unsloth` or `peft`, fixed for this process |
| `payload` | Closed object selected below |

The worker echoes schema, request ID, run ID, op and provider exactly. **Only worker frames** add `seq` (starts at 1, increments by one including the terminal) and `timestamp_utc` (RFC 3339 UTC ending in Z). Order by sequence, measure time with the host monotonic clock. SHA-256 fields are exactly 64 lowercase hex characters. All adapter IDs use the proposed `adp_` prefix and the same identifier grammar.

### Discovery and request payloads

First launch a `capabilities` request for the chosen provider using the v1 envelope. A successful reply must include `worker_frame.v1`, `adapter_manifest.v1` and the intended operation. Match the environment digest against host policy and reverify it on the separate operation launch. Reject incompatible replies without downgrading, switching providers or retrying training. A new major envelope requires separate host support. Close and reap the probe before work. A host may reuse a successful probe within the same authorized session only while the pinned executable and environment identities remain unchanged.

| Operation | Exact request payload fields |
|---|---|
| `capabilities` | Empty object. |
| `train` | `adapter_id`, `plan_sha256` of `in/plan.json`, `environment_sha256`, `max_wall_seconds`, `probe` containing only `prompt` and `max_new_tokens` per generation below. Freeze this public synthetic probe before the run. Bind `in/plan.json`, `in/base/` and `in/splits/{train,validation}.jsonl` only. The plan includes the sealed test digest, never its records. |
| `eval` | `adapter_id`, `manifest_sha256`, `environment_sha256`, `max_wall_seconds`, `split` equal to `validation` or `test`. Bind verified `in/adapter/`, `in/base/` and only the selected `in/splits/<split>.jsonl`. |
| `generate` | `adapter_id`, `manifest_sha256`, `environment_sha256`, `max_wall_seconds`, `prompt` (nonempty UTF-8, ≤8,192 bytes), `max_new_tokens` (integer 1–127). Bind verified `in/adapter/` and `in/base/` only. |

For each job, `max_wall_seconds` is an integer 1–600 within the approved budget. The host applies any lower remaining run limit. A new process never extends the authorization. Reject a mismatched manifest identity or provider before model load. Refuse malformed inputs without executing their content. For an unparseable envelope with no trustworthy correlation, exit with no frames and nonzero status. The host supplies the terminal failure for its own request.

### Worker events and results

Only training emits events. After actual device verification, send exactly one `{"event":"started","device":"cuda"}` before the first update. After each committed optimizer update send exactly one payload with `event="step"`, `step` (consecutive from 1), `loss_nats` (nonnegative), `grad_norm_l2` (nonnegative), `supervised_tokens` (positive integer for the step) and `elapsed_train_ms` (nondecreasing integer). Both metrics must be finite. Errors may precede any event.

Each successful request ends with one `result` and exit 0. Every returned `adapter_id` must equal the requested adapter ID. Its complete payload is as follows.

| Operation | Result payload |
|---|---|
| `capabilities` | `protocols`, `artifacts` and `operations` are nonempty unique arrays of version strings, artifact version strings and supported work operations respectively. `environment_sha256` identifies the approved inventory. |
| `train` | `adapter_id`, `candidate_sha256` of `out/candidate.json`, `completed_steps` equal to the last step and the plan target, and `probe_token_ids` from greedy evaluation of the frozen synthetic probe after the final update and before export. Apply the same bounds as generation. The host still has to validate and publish. |
| `eval` | `adapter_id`, `split`, `split_sha256`, `supervised_tokens` (positive integer), `sum_nats` and `cross_entropy_nats` per the artifact profile. Echo the requested split and match its frozen digest. |
| `generate` | `adapter_id`, `output_token_ids` (1 to `max_new_tokens` valid vocabulary IDs), `output_text` (UTF-8 string), `stop_reason` (`eos_token` or `max_new_tokens`). Include a generated EOS ID, omit special tokens from decoded text. Return only the continuation. |

Use the frozen chat rendering, reject prompt plus generation budget above 128 tokens and use greedy argmax with lowest-ID tie breaking. If the escaped result exceeds the frame limit, fail with `invalid_config` without splitting or truncating it. Stop on the first EOS, otherwise at the bound. If EOS is generated at the bound, report `eos_token`. Compare IDs on fresh reload. A successful CUDA trial does not imply C16 deterministic mode. The worker never claims native CPU bitwise guarantees.

## 3. Cancellation, errors and publication

One request per stdin. Keep it open until termination. Cancellation is a control frame with `kind="cancel"`, the original correlation fields and `payload={"reason":"user"}`. Other reasons are `deadline` and `resource`. The host sends the request and any control frames without blocking its watchdog. Repeat matching cancellation is idempotent. A mismatched ID or second request is a protocol violation. The control frame gets no independent terminal. Unexpected stdin EOF while running requests cancellation.

The worker polls at safe points around load, each update, evaluation, generation and export. Stop updates on cancellation. On any control cancellation return `cancelled` (130) if still able to reply. The host latches the first cause. Map user to `cancelled`, deadline to `worker_timeout`, memory to `out_of_memory`, disk to `insufficient_disk` and monitoring failure to `internal`. Start the deadline at launch and enforce it through pipe drain, tree exit, validation and commit. Include discovery in the overall budget. Start a separate two-second cleanup timer before attempting the cancel write. Terminate the tree if needed and never publish incomplete work.

A worker `error` payload has exactly `code` from the private table and `retryable`, a boolean true exactly for exit 4. Exit with the listed status. A nested lease is a host-only exception. No automatic retry.

| Exit | Codes |
|---|---|
| 1 | `internal`, proposed `worker_protocol` or `worker_timeout` |
| 2 | `invalid_argument` |
| 3 | `invalid_config`, `path_outside_root`, `unsupported_format`, `dataset_invalid`, `tokenizer_invalid` |
| 4 | `out_of_memory`, `insufficient_disk`, `lease_unavailable` |
| 5 | `backend_unavailable`, `device_unavailable` |
| 6 | `non_finite` |
| 7 | Proposed `adapter_corrupt` or `adapter_incompatible` |
| 130 | `cancelled` |

Buffer a terminal until stdout EOF, process exit and tree cleanup. Missing, duplicate, late or malformed frames, a correlation mismatch, or conflicting exit status invalidate success. The host emits exactly one final outcome even after a crash. A latched host cancellation or enforcement fault wins over later worker results and cleanup errors. Otherwise use `worker_protocol` for invalid transcripts and `internal` for host faults. Release no provisional success to clients.

Serialize cancellation with the host commit point. Before atomic registry rename, cancellation discards the candidate. After rename, success stands. For evaluation, commit at the atomic publication of the evaluation report, before emitting success. For generation and discovery, commit when emitting the validated result. No C12 checkpoint or resume promise accompanies adapter cancellation.

## 4. Proposed C16 mapping for review

- `omai adapter train --provider unsloth|peft --config FILE` resolves a validated plan, assigns a new ID and returns the published ID and manifest digest.
- `omai adapter eval --adapter ID --split validation|test` and `omai adapter generate --adapter ID --prompt TEXT` resolve the recorded provider. Generation defaults to 16 new tokens.
- The `worker_frame.v1` capabilities exchange is private to the host. The proposed `omai adapter providers --json` command can expose host-validated, qualified provider metadata through `adapter_providers.v1`. Capability replies and raw worker frames stay private.
- Ctrl+C or CTRL_BREAK_EVENT maps to cancellation. In `--json` mode the host emits validated public events and one final result or public error. C11 native checkpoint events cannot represent this lifecycle.
- STU-00 (`CLI_EXTENSION_PROPOSAL.md` §4) proposes `error_envelope.v2` for adapter CLI errors. Native commands retain strict C16 `error_envelope.v1`. Translate private `backend_unavailable` for a missing or unqualified provider, unavailable installation, or environment mismatch to `provider_unavailable` (exit 5). Keep `device_unavailable` for unavailable hardware (exit 5). Public v2 also carries `worker_protocol` and `worker_timeout` (exit 1), and `adapter_corrupt` and `adapter_incompatible` (exit 7).
- The host constructs public errors from local messages and allowlisted, non-sensitive details such as `provider`, `reason`, `mismatch` and `cleanup_verified`. Derive public `retryable` from C16 policy. A busy lease is retryable, whereas a nested lease (with `details.reason="nested"`), out-of-memory error and insufficient disk error are terminal. Never echo worker text, local paths or probe IDs. Report user cancellation with exit 130 after verified cleanup. STU-00 proposes exit 1 for failed process-tree cleanup, while the host retains the primary cause for its own diagnostics.
- The public extension requires separate review of its final error schema and cleanup mapping.

No native C11–C16 schema or command changes here. The proposed new IDs, errors, storage namespace and event mappings require review. Removing an optional environment should leave native behavior unchanged and produce a typed unavailable error only on affected commands.
