# C18 · Local PEFT adapter profile

**PROPOSED · Phase 0 · companion to [the worker protocol](PROTOCOL.md)**

A single `adp_` ID identifies an immutable LoRA delta. Loading requires the same verified, frozen local base, tokenizer, template, worker and environment. The native C12 loader, C15 bundle index, `latest` pointers, optimizer state and native model training remain independent. This profile offers no exact resume, merged weights or standalone base export.

## 1. Shape and identity

The JSON objects in [plan.json](examples/plan.json), [adapter_manifest.json](examples/adapter_manifest.json) and [held_out.json](examples/held_out.json) define the complete required keys, nesting and scalar types. Their values illustrate structure only. Every field is required. Reject duplicate, missing, unknown or null fields, unrecognized versions, invalid Unicode, non-finite numbers and excessive sizes before use. Arrays may vary in length as specified below. `packages` is a version map. All counts, byte sizes, IDs of tokens and durations are nonnegative safe integers. Byte sizes and dimensions are positive.

Use C0 conventions for UTF-8 without BOM, snake_case, UTC timestamps and lowercase hexadecimal SHA-256 over exact stored bytes, including final newlines. Use the protocol ID grammar. Add `adp_` for adapters, retain `ds_`, `tok_` and `run_`. A file descriptor contains only `path`, `bytes` and `sha256`. Paths are case-insensitively unique, relative to their own root with forward slashes. Never export absolute paths, host identities, private data, cache paths or credentials.

The host pins the expected inventory, license records, original plan bytes and authorized digests independently of worker input. Hash equality alone cannot attest source, rights or training behavior.

## 2. Frozen input plan · `adapter_plan.v1`

The host validates the config before launch, freezes the resolved plan bytes and sends their digest as `plan_sha256`. Accept at most 1 MiB of JSON and depth 16 for the plan, manifest and PEFT config individually. The published manifest embeds the same plan values. Compare them structurally and retain the hash of the original standalone bytes. Never hash a reserialization to infer the original digest.

| Section | Required meaning and invariants |
|---|---|
| `base` | Repository ID (`owner/model`), immutable 40-hex Git revision, exact stored weight dtype and compute dtype, exhaustive allowlist of consumed config, weight and index files under the local base root, and all resolved LoRA targets. Never interpret the repository ID as a URL or path. Each target specifies one unique module name and its real input and output widths from the approved architecture. |
| `tokenizer` | External tokenizer ID, complete asset file inventory under the base root, SHA-256 of the exact approved template UTF-8 bytes, renderer digest, EOS token ID and `response_eos.v1` policy. The host binds a reviewed rendering implementation. Reject template or tokenization drift. This tokenizer was pretrained outside C5. |
| `dataset` | Synthetic origin only for this pilot, dataset ID, digest of source bytes, digest of the versioned RSH-02 fixture recipe, `fixed_fixture.v1` and three split descriptors. Each carries exact ordered JSONL byte count, record count and digest. Deduplicate by normalized instruction before splitting. Require disjoint 64/16/16 train/validation/test membership. Verify prior to launch, seal test membership and withhold test bytes until separate evaluation. C4 hash buckets cannot guarantee these counts. |
| `provider` | Explicit name, worker entry-point digest, complete approved environment inventory digest, exact Python version and exact package versions keyed by normalized distribution name. Inventory binds interpreter, platform, wheel and dependency hashes, provider build and runtime components. Include torch, transformers, peft, safetensors and every installed dependency used, including Unsloth, Zoo and Triton when applicable. No ranges, implicit downloads or silent substitutions. |
| `lora` | Ordinary additive LoRA. Rank 8, alpha 16, dropout 0, target set exactly `q_proj` and `v_proj`, no quantization. Record the actual common adapter storage dtype. |
| `training` | Optimizer name, two AdamW betas, epsilon, weight decay, schedule, learning rate, seed, batch size, context, step and time limits. Proposed comparison uses AdamW (0.9, 0.999), epsilon 1e-8, no decay, constant 0.0002, seed 42, batch 1, length 128. Use a common frozen sample order and one update per batch. Limit steps to 1–20 and wall time to 1–600 seconds. Require the requested deadline to equal the plan limit and enforce any smaller remaining authorization. |
| `licenses` | Base, tokenizer, dataset and adapter license or consent references, plus nonempty approved local notice IDs covering the provider and dependencies. Check rights independently for use and distribution. Unknown, unresolved or unauthorized references block use. No license is inferred from a repository name. |

The proposed X-08 target is [Qwen2.5-0.5B-Instruct at 7ae5576](https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct/tree/7ae557604adf67be50417f59c2c2f167def9a775). Its runtime base is frozen FP16. Inspect and authorize the actual **source** dtype separately, including BF16 storage when present. A reviewed local conversion to F16 must bind its inputs, result hash and procedure in the approved inventory. BF16 source bytes grant no permission to execute BF16 kernels. A synthetic fixture is never a runnable configuration.

### Response scoring

Render the reviewed prompt prefix with the assistant marker. Its token IDs must be an exact prefix of the complete answer sequence. Reject an ambiguous boundary or a record longer than 128 tokens, without truncation. Supervise the answer tokens and exactly one final EOS. Exclude the entire prompt, padding and post-EOS formatting. Shift once so logit position `i-1` predicts target `i` under causal attention. Reject examples with no answer tokens.

Use inference mode with dropout disabled for scoring. For identical frozen validation tokens, record base and adapted metrics. Each metric contains a positive `supervised_tokens`, finite nonnegative `sum_nats` (sum of negative log probabilities via stable log-sum-exp) and `cross_entropy_nats = sum_nats / supervised_tokens`. Require the reported ratio within `1e-9 × max(1, abs(expected))` after float64 aggregation. This checks serialization arithmetic, separate from cross-device numerical tolerances. Neither native C13 window scores nor bits per byte are interchangeable with this measure.

## 3. Candidate and publication · `adapter_manifest.v1`

The worker returns three regular files in the private output directory. The host publishes their validated bytes in this proposed C3 extension.

| Worker output | Final path below `registry/adapters/<adapter_id>/` |
|---|---|
| `adapter_config.json` | `adapter_config.json` |
| `adapter_model.safetensors` | `adapter_model.safetensors` |
| `candidate.json` | `adapter_manifest.json` |

The candidate has the final manifest shape. Verify the following before publication and again when applicable on load.

- Require `profile="peft_lora.v1"`, original run and adapter IDs, creation time, matching plan and plan digest. `completed_steps` must match the last event and selected target. A deadline hit before completion fails the operation.
- `trainable_parameters` equals the observed count of trainable scalars and the sum of `rank × (in_features + out_features)` over resolved modules. No other parameter may be trainable. The fixture's two targets give `8 × (16+16+16+8) = 448` scalars.
- `runtime` declares OS, actual device, GPU family, driver and CUDA versions, worker wall and training milliseconds, and peak host and device MiB. Require `0 < train_ms <= wall_ms` within budget. Do not invent unavailable measurements. The host separately records startup, shutdown and peak process-tree use. Reconcile worker measurements with host limits.
- `validation` binds the two scores to the same split and supervised-token count. Record regressions honestly. A structurally valid artifact alone never qualifies a provider.
- `held_out` is always `{"status":"pending","split_sha256":"…"}` at export, matching the test digest. The test score belongs in a separate immutable report after reload.
- `files` contains exactly the two payload descriptors, once each. Exclude the manifest itself. Verify payload hashes after config sanitization. The terminal `candidate_sha256` binds the manifest bytes. Preserve them exactly when renaming. Before publishing, the host atomically persists the expected digest against the run and adapter IDs in its private, write-protected run record. On restart a record without a final directory is incomplete and cannot be loaded. A final directory must match its record and pass full validation. Fail closed on missing or mismatched records. Never overwrite an existing ID.

### Foreign serialization rules

Follow the [PEFT checkpoint format](https://huggingface.co/docs/peft/en/developer_guides/checkpoint) and [safetensors layout](https://github.com/huggingface/safetensors#format) with this narrower profile.

1. Validate `adapter_config.json` against an allowlist for the approved PEFT version. Require LoRA causal language modeling, ordinary alpha/r scaling, matching targets, rank, alpha and dropout, no bias updates, no extra modules to save, no weight merging, DoRA, rank stabilization, remote code or executable references. Reject unknown behavioral options. Sanitize `base_model_name_or_path` to the verified repository ID before hashing. Any revision must match. Explicitly supply the approved local base object on reload.
2. Parse the 8-byte little-endian header length with checked arithmetic. Require a nonempty header ≤16 MiB within the file and valid JSON with unique keys. Permit only vetted string metadata. Require exactly one A and one B tensor per approved module, named `base_model.model.<module>.lora_A.weight` and `base_model.model.<module>.lora_B.weight`. Reject foreign tensors, named-adapter suffixes or ambiguous alias mappings.
3. Require shapes A `[rank,in_features]` and B `[out_features,rank]`. Apply `W + (alpha/rank) × B × A` using PEFT's orientation. Accept only little-endian F16 or F32 adapter storage as frozen in the plan. Each byte range relative to the data section must equal the checked element product times 2 or 4. Sorted ranges cover the entire data section contiguously, without overlap, gaps or extra bytes. Verify all values are finite before loading.
4. Reject pickle, `.bin`, `.pt`, optimizer snapshots, scripts, archives and extra files. Never use a generic checkpoint loader. Native C0/C12 F32 persistence, native matrix layout and C15 self-contained bundles stay unchanged.

### Host commit and load

After terminal success, EOF and clean tree exit, open validated regular inputs without following links. Reject traversal, empty segments, alternate streams, absolute/device/UNC paths, links, junctions, reparse points and case aliases. Check containment and stable file identity at open. Enforce approved size caps before reading. Reject changes between checks.

Stage fresh copies under `registry/adapters/.staging-<random>/` on the same volume. Recheck payload lengths, digests, config and tensor profile against the copies. Flush and close both payloads. Write the validated manifest last, flush and close it. Atomically rename the directory without replacing an existing ID, following C3 retry limits and the [cancellation rule](PROTOCOL.md). Leave no discoverable partial adapter. Clean only the host's own failed staging area. Revalidate the pinned digest, dependencies and all payloads before every reload. A missing base or environment is an explicit failure. Never fetch replacements.

## 4. Evaluation after reload

Use a fresh worker for the identical greedy probe and compare the generated IDs to the training result’s `probe_token_ids`. The host retains the synthetic prompt, token budget, ID lists and manifest digest as private local evidence. Require exact equality before releasing test data. Freeze the candidate before the test split is exposed. For each subsequent evaluation, persist [adapter_eval.v1](examples/held_out.json) atomically under `runs/<evaluation_run_id>/adapter_eval.json`. Bind the evaluation run, adapter ID, manifest digest, exact provider and environment, selected validation or test split and its digest, plus the three score fields. Match the frozen run record. Never rewrite the published manifest. A missing or mismatched test report means held-out evaluation is unverified.

No qualification follows from these samples. Independent review must check observed gradients, frozen weights, real changes, lower validation loss, reload identity, resource use and offline behavior under the approved experiment.
