# RSH-02 · Offline behavior and proposed verification

**Source review · 2026-12-18 · revision 2**

The [candidate study](RSH_02_COMPATIBILITY.md) found several paths that can interact with network services, cached credentials or compiled code. This document proposes how a later authorized X-08 pilot and independent X-10 reproduction should test isolation. No provider was executed, no network capture was taken and no firewall change was made.

## 1. Evidence boundary

The [source index](SOURCES.md) distinguishes inspected repositories from library documentation. Environment settings reduce network activity but cannot establish containment. Qualification needs enforceable operating-system controls and evidence of attempted connections, including blocked attempts.

## 2. Findings

- The Unsloth loader includes a statistics path, a connectivity check and model lookup. In the inspected code, a Windows fork guard and local-only options can skip statistics. Never rely on that guard alone. Supply an approved directory for every model and tokenizer operation.
- Zoo can propagate offline options and enable accelerated Hub transfer when left unset. Its device probing code contains a PyTorch index check for ROCm. Behavior on the selected CUDA stack remains to be tested.
- Model loading, tokenizer corrections, Hub caches and optional kernel resolution can depend on additional files. Reject missing dependencies locally. Never execute suggested installers, remote model code or a vendor CLI.
- Run training in a separate process with a minimal environment. Reject unsafe pickle-based artifacts. A model-format check does not remove risk from higher-level Python code or generated kernels.

## 3. Additional software controls

The proposed worker receives an allowlisted environment. Treat these settings as secondary controls. Explicitly remove credentials, proxy settings and experiment tracking configuration inherited from the launcher.

| Variable / argument | Value | Effect |
|---|---|---|
| `HF_HUB_OFFLINE` | `1` | Hub refuses network · `unsloth_zoo` propagates to the other two |
| `TRANSFORMERS_OFFLINE` | `1` | transformers offline |
| `HF_DATASETS_OFFLINE` | `1` | datasets offline (belt and braces · datasets not called) |
| `HF_HUB_DISABLE_TELEMETRY` | `1` | documented Hub telemetry off |
| `HF_HUB_ENABLE_HF_TRANSFER` | **`0`** | **must be set** — unset is auto-flipped to `1` by `unsloth_zoo` on U1 |
| `HF_HUB_DISABLE_XET` | `1` | no Xet client path |
| `HF_HUB_DISABLE_IMPLICIT_TOKEN` | `1` | do not read token file implicitly [D] |
| `UNSLOTH_DISABLE_STATISTICS` | `1` | skip `get_statistics` (U1) |
| `UNSLOTH_USE_MODELSCOPE` | unset | leave default |
| `HF_HOME`, `HF_HUB_CACHE`, `TRANSFORMERS_CACHE` | Empty private directories | Keep model and credential caches isolated. |
| `TRITON_CACHE_DIR`, `TORCHINDUCTOR_CACHE_DIR`, `TORCH_HOME` | Per-invocation directories | Isolate compiled code and auxiliary files. |
| `TOKENIZERS_PARALLELISM` | `false` | Bound auxiliary concurrency. |
| Model and tokenizer calls | `local_files_only=True`, `trust_remote_code=False`, `token=None` | Require a complete local artifact set. |
| Experiment reporting | Disabled | Prevent unintended integrations. |

## 4. Storage and executable inputs

Restrict reads to the verified environment, immutable local base, tokenizer, accepted inputs and required system libraries. Keep staging, caches and temporary files private to the invocation. Refuse unsafe paths, pre-existing cache links and unverified executable content. Compare a before-and-after inventory of allowed writes. Check cleanup after every outcome, including cancellation, timeout and crash.

## 5. Privacy

Use the [synthetic fixture](PILOT_FIXTURE_SPEC.md). Exclude prompts, model responses, credentials, raw environment values, personal paths, source data and packet payloads from reports. Keep only sanitized evidence needed for replay, such as component digests, stage names, aggregate counts, attribution scope and test outcomes. Never publish raw diagnostic captures.

## 6. Proposed negative and positive controls

1. Establish an approved, isolated test boundary covering the host, worker and every descendant before the first capability probe. Include both IP families, DNS and inherited handles. Refuse launch if the boundary cannot be established or verified.
2. Validate telemetry using an isolated local control endpoint and a separate tagged control process. Verify that an allowed local event is observable and a denied attempt is both blocked and attributed. Test descendant coverage. Do not send traffic to third parties.
3. Start the candidate with fresh caches under the same boundary. Observe discovery, imports, model and tokenizer resolution, training, evaluation, save, shutdown, fresh-process reload, generation and cleanup. Repeat for missing files, cancellation and timeout.
4. Require zero external attempts and zero successful external connections by the candidate or descendants. Separate the deliberate control events. Any unexplained event, missing telemetry, unenforced interval, incomplete process attribution or unverified cleanup fails qualification.
5. Preserve sanitized evidence and restore all temporary controls. Repeat independently with the same exact pinned components and data. A result for one provider or version never qualifies another.

## 7. Evidence status

Here **[S]** denotes source or metadata evidence and **[A]** an assumption requiring verification.

| Statement | Status |
|---|---|
| `get_statistics` skip conditions and Windows fork guard | [S] source |
| `unsloth_zoo` auto-enables `HF_HUB_ENABLE_HF_TRANSFER` when unset | [S] source |
| `unsloth_zoo` propagates any offline flag to all three | [S] source |
| `device_type.py` PyTorch index probe (ROCm path) | [S] call exists · [A] not reached on CUDA |
| `_auto_install.py` only prints | [S] source |
| `transformers 5.27.1` requires `kernels` | [S] PyPI metadata |
| `kernels` behaviour offline | **[A] unverified — X-08** |
| `huggingface_hub 2.8.0` offline internals | **[A] unverified** |
| `unsloth` tokenizer helpers never fetch when given a local dir | **[A] unverified — X-08** |
| Zero egress during the workflow | **[A] unverified — the §6 test is required (tree-wide OS egress denial + attributed telemetry + blocked control)** |
| No egress in `unsloth_cli`/`studio` | **[A] not reviewed — do not run** |
