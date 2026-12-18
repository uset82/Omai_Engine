# ADR-018 · Optional local training providers

**Proposed.** This decision is open for [architectural review](../../../MASTER_TASK_PLAN.md#t-adr-018). It grants no permission to obtain a model, install a dependency, run a pilot, access a GPU or add production code.

## Problem

The [native MVP](MASTER_TASK_PLAN.md#native-acceptance) must train a small model from scratch on a CPU and run locally even when Python is absent. Later, a user may want to train a low-rank adapter against an existing base model. That workflow introduces a second tokenizer, model-specific prompt templates, foreign dependencies and separate redistribution terms. It produces an artifact that cannot operate by itself.

## Proposed decision

Keep the Go/GoMLX engine and its [native formats](CONTRACTS_V1_PROPOSAL.md) independent. A future Go host may invoke an explicitly selected, pre-provisioned Python worker as a child process. The host controls inputs, capabilities, limits, the complete process tree and publication. The worker receives the minimum authorized files for one operation. It cannot extend the CLI, publish to the registry or choose another provider.

| Approach | Benefit | Constraint or reason to defer |
|---|---|---|
| Native training and [native bundle fine-tuning](../../../MASTER_TASK_PLAN.md#t-x-03) | One runtime, full checkpoints and a shared data model | Continue independently. Native support for unrelated pretrained layouts would need a separate import design. |
| Transformers and PEFT, explicit `peft` | Candidate baseline for LoRA with fewer accelerator-specific assumptions | Requires independent environment validation, offline proof, licenses, memory checks and a specific base. |
| Unsloth, explicit `unsloth` | Candidate comparison for supported hardware | Kernel availability, package constraints, startup behavior and component-specific licenses must be evaluated for the exact build. Speedups remain unmeasured. |
| Embedded Python or a permanent service | Potential process reuse | Introduces process-wide state or a network lifecycle into the local workflow. Defer until measurements justify the added complexity. |
| Native reimplementation of each provider | More control over runtime and formats | Needs separate design and numerical parity evidence for every supported architecture. |

### Selection and withdrawal

Training requires an explicit choice of `peft` or `unsloth`. Evaluation and generation use the provider recorded in the adapter manifest. The host checks the qualified build, environment digest and model inventory before loading the adapter. If the binding is unavailable, the [proposed CLI](../../../lanes/antigravity/X-09/CLI_EXTENSION_PROPOSAL.md) returns `provider_unavailable`. It never retries with a different provider. Native commands never search for Python or initialize a worker.

A security advisory, a licensing decision, an environment change or a failed reproduction can invalidate a qualification. The host removes the affected binding and leaves the adapter, its provenance and its notices intact. Re-enabling the build requires fresh qualification.

## Trust boundary

1. **Resolve before launch.** The host checks an independently maintained inventory of approved interpreter, entry point, environment, model, tokenizer, template and rendering procedure. Require immutable revisions, exact paths under approved roots, sizes, digests, provenance and rights. Reject missing or unexpected files, escapes, reparse points, device paths, executable serialization, unreviewed templates and remote model code. A worker-supplied digest cannot replace the prior inventory.
2. **Isolate each request.** Use explicit argv without a shell, an allowlisted environment, restricted inherited handles and private temporary directories. Give the worker read-only inputs and its own output area. Exclude credentials, user package overrides, external caches, uploads, telemetry and automatic installation. Establish filesystem restrictions and outbound denial for the tree before launch. A Windows Job Object can enforce process lifetime and resource limits. It provides no proof of network or filesystem isolation.
3. **Probe capabilities privately.** A five-second metadata query checks C18 protocols, artifact versions, operations and environment digest. It imports no training stack, takes no lease and touches neither weights nor CUDA. Close and reap it before work. A probe cannot establish that a kernel executes or that a build qualifies.
4. **Run a bounded operation.** Follow the [worker protocol](../../../lanes/codex/C18/PROTOCOL.md). Correlate one request and its ordered replies over private JSON Lines pipes. Enforce size, field and version constraints, validate the terminal result and reject extra frames. Drain stderr and stdout concurrently. Keep diagnostic codes bounded and sanitized. Raw worker messages, prompts, generated probe tokens and stack traces never reach C11 events or Studio.
5. **Handle interruption.** Latch the first cause. Start the two-second cleanup timer before writing the cancel frame. Enforce the total deadline through pipe drain, tree exit, validation and commit. Terminate any remaining descendants, quarantine incomplete output and report cleanup failures. Release matching reservations after verified exit. Cancellation after a successful atomic rename preserves that committed artifact.
6. **Validate and publish.** The host independently checks the [adapter manifest](../../../lanes/codex/C18/ADAPTER_MANIFEST.md), exact module set, tensor names, shapes, dtypes, sizes, offsets, finite values and payload hashes. Persist the expected manifest digest in a protected local record before an atomic, no-overwrite publication to `registry/adapters/<adapter_id>/`. A missing or mismatched record prevents loading. Store fresh-process evaluation separately at `runs/<evaluation_run_id>/adapter_eval.json`.

An adapter requires its exact frozen base and tokenizer. Reject it as a native checkpoint or self-contained bundle. Do not merge it into the base, promise exact optimizer resume, infer compatibility from file extensions or reinterpret precision. A future conversion would require a decision, source and output identities, precision evidence and a separate test suite.

## Prerequisites and decision order

The [compatibility review](../../research/unsloth/RSH_02_COMPATIBILITY.md), [C18 boundary](CONTRACTS_V1_PROPOSAL.md#c18) and [future CLI surface](../../../lanes/antigravity/X-09/CLI_EXTENSION_PROPOSAL.md) can be reviewed as documents. Owner decisions are distinct. D12b through D12e follow native G-MVP.

| Decision | Evidence required |
|---|---|
| D12a · architecture | RSH-02 and C18 evidence, independent ADR review and a recorded decision. A positive decision opens G-EXP-0. |
| D12b · dependencies and licenses | After D12a, review exact artifacts, hashes, transitive dependencies, redistribution scope, obligations and notices for each candidate. |
| D12c · base and tokenizer | After D12b, approve a prior inventory covering repository, immutable revision, every model, tokenizer and template file, sizes, checksums and rights. Missing evidence requires separate preflight review before any download. |
| D12d · provisioning | After D12b, specify storage, installation identity, free space, retention and removal procedures outside source and native data storage. |
| D12e · resources | After D12a, confirm the bounded run, device, memory and disk limits with independent preflight. |
| D12f · production integration | After D12a, identify each proposed production path, including any `internal/provider/` package, under the reviewed C16 extension. Confirm ownership before use. |

A standalone pilot additionally requires G0, accepted G-MVP, G-EXP-0, independent C18 approval and D12b–e. Together these prerequisites lead to G-EXP-1. D12f applies to the production route. Skipping the provider track cannot affect native completion.

### Open inventory requirement

The [model inventory](../../research/unsloth/SOURCES.md) still lacks SHA-256 digests of the contents of `tokenizer.json`, `vocab.json` and `merges.txt` for the proposed Qwen revision. The repository's Git object IDs cannot establish those digests. D12c stays open until the inventory is complete. Retrieving any missing files requires separate authorization.

## Proposed bounded pilot

The [compatibility review](../../research/unsloth/RSH_02_COMPATIBILITY.md) recommends evaluating Transformers and PEFT (F1) first if a pilot is approved. An Unsloth comparison (U1) requires its own approval. A matched PEFT control (F0) would use the same PyTorch and Transformers versions as U1 to separate provider effects from dependency changes. Both U1 and F0 require review of the older dependencies before use.

[X-08](../../../MASTER_TASK_PLAN.md#t-x-08) tests one explicitly authorized environment at a time. The candidate is Qwen2.5-0.5B-Instruct with a frozen FP16 runtime base and LoRA rank 8, alpha 16 on `q_proj` and `v_proj`. Verify the stored source dtype separately and require a reviewed conversion if needed. Use a maximum sequence length of 128, batch 1, learning rate 0.0002 and seed 42. Stop at the first of 20 updates or 600 seconds. No listed candidate or estimate is a validated configuration.

Before launching a worker, verify the approved package inventory and licenses, keep the system Python installation unchanged and resolve all model inputs locally with remote code disabled. Require an observed blocked connection attempt under the same operating system restrictions as the worker. If the control cannot demonstrate enforcement, stop before training.

Use only the [synthetic fixture recipe](../../research/unsloth/PILOT_FIXTURE_SPEC.md). Deduplicate normalized instructions before assigning 64 training, 16 validation and 16 test examples. Freeze ordered file and token-stream digests separately under `fixed_fixture.v1` and `pilot_fixture.v2`. Fit only on training inputs. Verify the template and prefix without truncation, apply a single causal shift and score only label tokens and one EOS. Divide the sum of negative log likelihoods by the total count of supervised tokens. Keep test bytes unavailable until the candidate is frozen and reloaded.

The host acquires `cpu-bench` and then `gpu0`, unwinds partial acquisition, rechecks available capacity and passes `OMAI_LEASE_HELD` to its child. Allow one heavy job at a time. Require at least 5,120 MiB free VRAM and 12,288 MiB available RAM. Cap device use at 4,096 MiB and the process tree at 8,192 MiB RAM. Preserve 50 GB free after projected writes, including caches and staging. Monitor through completion, fail closed on lost coverage and release in reverse order.

### Evidence required for an accepted pass

1. Adapter gradients are finite with a nonzero training signal.
2. Frozen base files retain their original hashes.
3. Adapter weights change from initialization.
4. Validation cross-entropy improves against the frozen base using identical tokens and masks.
5. A fresh process reproduces the same greedy token IDs on a private probe.
6. Held-out test evaluation occurs separately after candidate freeze.
7. [Offline checks](../../research/unsloth/OFFLINE_BEHAVIOR.md) cover discovery, training, reload and every descendant, with an observed blocked control, successful local IPC and no unexplained connections.
8. Record measured wall and training time, memory peaks, disk usage, active device and complete process cleanup within the authorized limits.

Report missing evidence and negative results. Test provider absence, invalid frames, wrong base, invalid template, corrupted tensors, memory pressure, timeout, cancellation and worker crash. Verify native regressions and ensure neither an orphan nor an incomplete published adapter remains. Only an independently accepted pass opens `X-08-PASS` for the exact provider, build and model combination.

### Independent qualification and integration

[X-10](../../../MASTER_TASK_PLAN.md#t-x-10) independently rebuilds the environment from the approved inventory and reproduces all eight checks. Specify tolerances before comparing, explain measured differences and audit path controls, command construction, isolation, credentials, parser behavior, dependency licenses and removal. Record G-EXP-2 as `qualified`, `not qualified` or `incomplete` per combination. Missing measurements or unexplained differences leave qualification incomplete.

Only a qualified combination, approved C16 extension, C18 and D12f can proceed through G-EXP-3 to [X-09](../../../MASTER_TASK_PLAN.md#t-x-09). The Go CLI owns provider selection, typed failures, cancellation and output. Keep native JSON and exit meanings intact. Distinguish an unavailable provider from an unavailable device. Require a further independent regression review for G-EXP-4, including the entire native workflow with Python absent.

Future [Studio requirements](../studio/EXTERNAL_PROVIDERS.md) consume only the verified CLI. Show the base dependency, provider, missing capabilities, cancellation and provenance. Disabling the provider leaves native datasets, checkpoints, bundles and events usable. Retain artifact provenance and notices while any adapter remains.

## Distribution questions

Review the [dependency matrix](../../research/unsloth/DEPENDENCY_MATRIX.md) and [component inventory](../../research/unsloth/LICENSE_INVENTORY.md) for the exact package contents, including optional accelerators, bundled components and model-specific rights. The engine license alone cannot settle permission to bundle them. Leave redistribution, downloads and execution outside this draft. A changed wheel, model revision or environment needs renewed evidence.
