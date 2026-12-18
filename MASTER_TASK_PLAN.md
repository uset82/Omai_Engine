# OmAI Engine · Master task plan

The first release target is an offline CPU workflow. A user can bring local text, train a small model, stop, resume, evaluate and generate from a verified checkpoint. The core uses Go with GoMLX behind a replaceable compute interface. Flutter Studio follows a verified CLI.

**Publication snapshot** · 6 of 54 tasks have passed checks, independent review and integration. These six cover planning, interface design, research and reproducible synthetic fixtures. The engine commands, Studio and optional experiments below describe planned capabilities. They are unavailable in this snapshot.

## How to contribute

1. Read the [contribution guide](CONTRIBUTING.md) and [project rules](rules.md). Search issues and pull requests by task ID. **Confirm availability and file scope with the maintainer before starting**, even when every prerequisite looks complete.
2. Check the [engineering plan](docs/architecture/engine/MASTER_TASK_PLAN.md) and [contract status](docs/contracts/CONTRACTS.md). A proposal or a checked box grants no permission to change a shared interface, install dependencies, download weights, use private data or run experiments.
3. Include the task ID, exact test commands, observed results and untested scope in the pull request. Use synthetic fixtures and explain failure cases. Keep only the agreed changes in the patch.

**Reading the cards** · “Start after” requires integrated prerequisites. “Gates” lists decisions or evidence to confirm with the maintainer. “Before acceptance” adds work that may proceed in parallel. Tasks without listed dependencies still require confirmed scope. Each card describes the outcome a reviewer should reproduce.

**Tracking progress** · Maintainers update the three boxes independently for a tested delivery, acceptance by a non-author and verified integration into the main branch. A task counts as complete only with all three. Earlier checks may remain visible while a correction is pending. A phase closes when its required tasks and exit conditions hold. Optional work stays outside the native MVP.

| Phase | Scope | Exit evidence |
| --- | --- | --- |
| 0 | [Preparation](#t-pln-00) | Reviewed foundations and research, repeatable fixtures and the CMP-01 design |
| 1 | [Contracts and foundations](#t-gov-01a) | G1 and G1-B |
| 2 | [Data and models](#t-dat-01) | G2 |
| 3 | [Training and CLI](#t-trn-01) | G3 and G-MVP |
| 4 | [Studio](#t-stu-01) | Desktop workflows verified against the CLI |
| 5 | [Optional extensions](#t-x-01) | Evidence for the approved subset only |

## Decisions and gates

- **G0** records the initial decisions on scope (D1), shared file ownership (D2), the Windows Go environment (D3), independent validation (D4), module identity (D5), licensing (D6), integration authority (D7), recovery (D10) and prior tooling review (D11). **REA-720** names that earlier tooling prerequisite outside these 54 tasks. **V2** requires verification of the integrated ownership map.
- **G1** requires the core contracts and integrated VRF-01 and FND-01. **G1-B** requires a positive CMP-01 recommendation. A failed feasibility test requires an architectural decision before compute work resumes.
- **G2** verifies bigram convergence and transformer forward and gradient agreement with REF-01. **G3** verifies the integrated CPU CLI from training through export. **BEN-CPU** requires the E2E-02 repeat run to finish and release the CPU.
- **D8** determines whether to test a specific GPU configuration after G3 or document its exclusion. **GPU-OK** requires measured parity. **G-MVP** requires AT-01 through AT-12, BEN-01, a GPU report or documented exclusion, and updated project documentation. **D9** covers Studio and its Flutter SDK.
- **W5** opens the selected expansion scope. Each matching X-01 through X-07 gate means explicit approval for that experiment. The provider decisions appear in Phase 5.

## Phase 0 · Preparation

- [x] Complete PLN-00, RSH-01, STU-00, SYN-01 and the design portion of CMP-01. Confirm G0 for the transition.

CMP-01 Part A is documented. Its single status record stays in Phase 1 until the executable feasibility work is verified. RSH-02, C18 and ADR-018 are optional design work.

<a id="t-pln-00"></a>

### PLN-00 — Define the native engine and its milestones

Review the architecture, contract proposals, feasibility study and dependency graph together. Check every task has a feasible route, detect cycles and keep the native CPU path independent of optional providers.

- [x] Checks passed
- [x] Independent review accepted
- [x] Integrated

<a id="t-rsh-01"></a>

### RSH-01 — Inventory upstream licenses and dependencies

Trace the proposed GoMLX module closure. Record source URL, version, license and notice obligations for each entry. Have a second reader spot-check five entries and flag all unresolved redistribution terms.

- [x] Checks passed
- [x] Independent review accepted
- [x] Integrated

<a id="t-stu-00"></a>

### STU-00 — Map Studio actions to the proposed CLI

Describe the desktop flow from import to inference. Map every action to a CLI command, JSON result or event, including errors and cancellation. Review the mapping for capabilities the CLI cannot provide.

- [x] Checks passed
- [x] Independent review accepted
- [x] Integrated

<a id="t-syn-01"></a>

### SYN-01 — Generate reproducible synthetic corpora

Generate grammar text, Markov bytes, JSONL and edge cases including invalid UTF-8, mixed line endings, duplicates and empty input. Regenerate twice in isolation and compare all bytes and SHA-256 digests with the published expectations.

- [x] Checks passed
- [x] Independent review accepted
- [x] Integrated

<a id="t-rsh-02"></a>

### RSH-02 — Assess optional training providers

**Optional**

Compare Unsloth and a Transformers/PEFT fallback using source and package metadata. Review hardware constraints, licensing, offline behavior, fixture design and unresolved risks. Keep proposed pins separate from verified installations.

- [x] Checks passed
- [x] Independent review accepted
- [x] Integrated

<a id="t-c18"></a>

### C18 — Specify the worker protocol and adapter artifacts

**Optional** · **Before acceptance** RSH-02

Define versioned frames, plans, fixtures, adapter manifests and evaluation records. Review examples for framing errors, identity and hash mismatches, path escapes, cancellation and fail-closed behavior. Keep adapters separate from native checkpoints.

- [x] Checks passed
- [x] Independent review accepted
- [x] Integrated

<a id="t-adr-018"></a>

### ADR-018 — Decide the external training boundary

**Optional** · **Before acceptance** RSH-02, C18

Review the research and C18 together. Document process isolation, data consent, artifact ownership, rollback, provider qualification and required decisions. Record the architecture outcome separately from permission to run a pilot.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

## Phase 1 · Contracts and foundations

- [ ] Complete the foundation tasks and confirm G1 and G1-B.

Integrate the context checks before introducing Go files. For Go work, check formatting, run `go vet ./...` and `go test ./...`, then run the task-specific checks.

<a id="t-gov-01a"></a>

### GOV-01a — Activate the approved ownership map

**Start after** PLN-00, REA-720 · **Gates** G0, D2, D11

Check that the revised scopes are disjoint, every planned path resolves to its approved owner and active work stays intact. Verify the integrated map before declaring V2 active. Limit the change to the ownership map.

- [x] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-gov-01b"></a>

### GOV-01b — Align shared project guidance

**Start after** GOV-01a · **Gates** G0, V2

Bring project rules, decision records and contract guidance into agreement with V2. Verify links, shared scope and context checks against the integrated tree. Preserve deferred decisions explicitly.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-con-01"></a>

### CON-01 — Review the native contracts

**Start after** GOV-01b · **Gates** G0

Resolve C0–C16 one by one. Record approval or a documented architectural deferral, identify the interfaces required by the next tasks and resolve incompatible changes before implementation. Finish this review before FND-01.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-vrf-01"></a>

### VRF-01 — Enforce phase boundaries in verification

**Start after** GOV-01b · **Gates** G0, D3

Allow the approved Go phase while rejecting premature Studio code. Show the check passes on the baseline and fails on a deliberately premature Flutter fixture. Integrate it before the first Go source lands.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-cmp-01"></a>

### CMP-01 — Establish Windows GoMLX feasibility

**Part A** documents source findings and risks. **Part B** requires integrated VRF-01 and RES-01, G0, D3 and approval of exact dependencies. Check matrix operations, gradients, falling loss, optimizer export and reload, determinism and memory. Record versions, hashes, measurements and a recommendation. Reproduce the state round trip independently.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-res-01"></a>

### RES-01 — Reserve local compute resources safely

**Start after** CON-01 · **Gates** G0

Implement the C9 lease protocol in Windows PowerShell 5.1. Test contention with a single winner, stale owners, reused process IDs and release by the correct owner only. Validate the recorded lease shape.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-fnd-01"></a>

### FND-01 — Establish the Go module and shared primitives

**Start after** CON-01, VRF-01 · **Gates** G0, D3, D5, V2

Use `github.com/uset82/Omai_Engine` and standard-library dependencies only. Validate C2 tensor shapes, element counts and finiteness. Test absolute and relative comparisons, including NaN, infinity and inconsistent dimensions.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-mdl-01"></a>

### MDL-01 — Build and validate model configurations

**Start after** FND-01, CON-01 · **Gates** G0

Check every preset against the C7 parameter formula. Verify canonical JSON and seeded initialization against a golden digest. Reject invalid dimensions, unsupported options and unknown fields. Cross-check the tiny preset once REF-01 lands.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-sto-01"></a>

### STO-01 — Protect local reads and atomic writes

**Start after** FND-01 · **Gates** G0, V2, D4

Confine paths to the configured root. Reject traversal, symlinks and Windows junction escapes. Verify interrupted writes preserve the previous readable version and run the junction case on Windows during review.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-cmp-02"></a>

### CMP-02 — Implement the CPU backend and bigram baseline

**Start after** FND-01, CMP-01 · **Gates** G0, G1-B · **Before acceptance** MDL-01

Implement the C8 compute interface, hardware probe, device selection and fallback using validated GoMLX versions. On a deterministic Markov sequence, bring training loss within 2% of independently computed empirical conditional entropy.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-ckp-01"></a>

### CKP-01 — Read and write non-executable tensors

**Start after** FND-01 · **Gates** G0

Implement bounded F32 Safetensors I/O. Verify interoperability in both directions with an independent implementation. Reject malformed offsets, oversized headers and truncated data. Record at least 60 seconds of reader fuzzing without panic.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-ref-01"></a>

### REF-01 — Publish independent numerical references

**Start after** CON-01, SYN-01 · **Gates** G0, V2, D4

Derive the tiny transformer forward pass, masked loss and gradients. Capture weights, inputs, outputs and gradients in reproducible reference fixtures. Compare against central differences and regenerate byte-identical fixtures.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-ref-02"></a>

### REF-02 — Derive optimizer and metric references

**Start after** REF-01 · **Gates** G0, V2, D4

Publish three AdamW steps with global clipping and the C7 decay mask. Check warmup and cosine boundaries, masked metrics and resume expectations independently against C8, C10 and C13.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

## Phase 2 · Data and models

- [ ] Verify the data pipeline, numerical references, compute and persistence tasks and confirm G2.

Use synthetic inputs with stable hashes. Report numerical tolerances, seeds and execution settings alongside comparisons.

<a id="t-dat-01"></a>

### DAT-01 — Import local text and JSONL

**Start after** STO-01, SYN-01, CON-01 · **Gates** G0

Validate paths, encoding and record structure. Keep duplicates in one split even when input order changes. Repeat the grammar import and compare manifest digests. Reject empty splits and detect tampered split files.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-tok-01a"></a>

### TOK-01a — Implement byte tokenization

**Start after** STO-01, CON-01 · **Gates** G0

Fuzz byte-for-byte round trips, treat literal special-token text as bytes and return a typed error for out-of-range IDs. Verify a stable tokenizer manifest digest.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-dat-02"></a>

### DAT-02 — Persist validated token shards

**Start after** DAT-01, TOK-01a · **Gates** G0

Round-trip token streams through 16-bit and 32-bit storage. Verify width selection and reject truncation, hash mismatches and IDs outside the vocabulary.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-tok-01b"></a>

### TOK-01b — Train and apply byte-pair encoding

**Start after** TOK-01a, DAT-01 · **Gates** G0

Train only on the training split. Check golden merges, deterministic tie-breaking under shuffled input and fuzzed round trips. Record training time for a 4,096-token vocabulary on the grammar fixture.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-cmp-04"></a>

### CMP-04 — Implement the causal transformer

**Start after** CMP-02, MDL-01 · **Gates** G0 · **Before acceptance** REF-01

Build the C7 decoder with causal attention, RMSNorm, GELU and a tied output head. Compare logits, masked cross-entropy and gradients with REF-01. Repeat float64 gradient checks independently.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-res-02"></a>

### RES-02 — Implement interoperable Go leases

**Start after** RES-01, FND-01 · **Gates** G0, V2, D4

Read and publish C9 leases with the same ownership and recovery rules as RES-01. Race the Go and PowerShell implementations on Windows and prove exclusive acquisition and safe release in both directions.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-cmp-05"></a>

### CMP-05 — Verify a transformer training step

**Start after** CMP-04 · **Gates** G0 · **Before acceptance** REF-02

Apply clipping and AdamW, restore every optimizer slot and reject non-finite updates. Test cancellation on either side of a committed step. Reproduce the three-step REF-02 trajectory and record numerical tolerances.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-evl-01"></a>

### EVL-01 — Evaluate held-out data

**Start after** CMP-02 · **Gates** G0

Reject the training split and bind each report to a verified split identity. Check token-weighted loss, perplexity and special-token masking against C13 vectors, including empty and invalid cases.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-trn-02"></a>

### TRN-02 — Sample batches reproducibly

**Start after** FND-01 · **Gates** G0

Create shifted targets from windows of T + 1 tokens. Verify every window occurs once per epoch, restore the cursor exactly and advance only after a committed update. Test with an in-memory source.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-ckp-02"></a>

### CKP-02 — Publish complete checkpoints atomically

**Start after** CKP-01, STO-01, MDL-01 · **Gates** G0

Save model, optimizer, training cursor and lineage with integrity checks. Inject a crash before publication, reload the previous checkpoint and test retention. Reject corrupt, unexpected or incompatible files.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

## Phase 3 · Training and CLI

- [ ] Verify the CPU workflow, resolve the optional GPU decision and confirm G3 and G-MVP.

The acceptance cases below define the native release evidence. An optional provider cannot satisfy a native test.

<a id="t-trn-01"></a>

### TRN-01 — Train, cancel and resume a run

**Start after** CMP-02, CKP-02, TRN-02, EVL-01 · **Gates** G0 · **Before acceptance** REF-02

Emit C11 events and preserve the last good checkpoint on failure. Compare a 20-step deterministic CPU run with a 10-step run resumed to 20 using the same schedule. Require bit-identical losses and final state in that mode and independent reproduction.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-inf-01"></a>

### INF-01 — Generate text locally

**Start after** CMP-02, TOK-01a, CKP-02 · **Gates** G0

Implement greedy and seeded sampling with temperature, top-k and top-p. Verify repeatability on deterministic CPU, context truncation, end-of-sequence stopping and length limits using fixed logits and real model outputs.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-reg-01"></a>

### REG-01 — Register and export portable models

**Start after** CKP-02, TOK-01a, MDL-01 · **Gates** G0

Package inference weights, tokenizer, configuration and provenance. Exclude training records, private paths and optimizer state. Verify imported CPU logits against the original bit for bit and reject modified bundles.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-cli-01"></a>

### CLI-01 — Connect the workflow through the CLI

**Start after** DAT-01, DAT-02, TOK-01a, MDL-01, TRN-01, EVL-01, REG-01, CMP-02 · **Gates** G0 · **Before acceptance** INF-01, RES-02, TOK-01b

Build `omai`. Exercise import, configuration, training, resume, evaluation, generation and export through C16. Check shard interface conformance, structured events, exit codes, diagnostics and resource contention. Require `go build ./cmd/omai`.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-e2e-01"></a>

### E2E-01 — Run the native acceptance suite

**Start after** CLI-01, CMP-05, TOK-01b · **Gates** G0, V2, D4

Run AT-01 through AT-11 below on synthetic fixtures. Preserve reproducible commands and outputs. Report runtime, peak resident memory and time waiting for resource access separately.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-e2e-02"></a>

### E2E-02 — Verify offline reproducibility

**Start after** E2E-01 · **Gates** G0, V2, D4

Run AT-12. Audit network-capable dependencies, repeat the full workflow with unreachable proxies and compare deterministic results. Record the limits of the evidence and any separately authorized network isolation test. Release the CPU benchmark window.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-ben-01"></a>

### BEN-01 — Measure CPU performance and resource use

**Start after** CMP-05, CKP-02, RES-01, E2E-01, INF-01 · **Gates** G0, V2, D4, BEN-CPU

Record hardware, throughput, step time, peak memory, checkpoint size and save/load latency. Reproduce the required CPU results within ±15%. Report any authorized GPU results separately under the same repeatability rule.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-cmp-06"></a>

### CMP-06 — Check CUDA compatibility and parity

**Optional** · **Start after** CMP-05, RES-01, CLI-01 · **Gates** G0, D8

After G3 and D8, test only the approved configuration. Compare CPU and GPU outputs, gradients, updates and memory use. Record measured tolerances or an explicit GPU exclusion. A skip leaves GPU-OK unset.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

### Native acceptance cases

| Case | Required observation |
| --- | --- |
| AT-01 | Repeat import produces identical manifest hashes. Invalid input returns typed errors. |
| AT-02 | The `small-1m` preset with 4,096 vocabulary entries has 1,328,256 parameters. Recalculate for other vocabulary sizes. |
| AT-03 | Equal seeds reproduce initialization hashes. Changing the seed changes the hash. |
| AT-04 | Grammar loss falls below 0.5 × ln(vocabulary size) within the approved step budget. Bigram entropy error is at most 2%. |
| AT-05 | Structured training events match human-readable losses. Diagnostics stay outside the event stream. |
| AT-06 | Published hashes verify and an interrupted save leaves the previous checkpoint usable. |
| AT-07 | With warmup 4 and schedule length 20, resuming at step 10 reproduces steps 11–20 and the final state bit for bit on deterministic CPU. |
| AT-08 | Reloaded validation loss differs from the recorded value by at most `1e-6`. |
| AT-09 | Fixed-seed generation reproduces the full output and respects end-of-sequence and length limits. |
| AT-10 | A fresh process reproduces exported CPU logits bit for bit and greedy output matches. A tampered bundle fails to load. |
| AT-11 | Tiny-model outputs and gradients agree with independent references and float64 central differences within approved tolerances. |
| AT-12 | Network-capable dependencies are accounted for and the repeat run succeeds with unreachable proxies. Record any gaps in network isolation evidence. |

## Phase 4 · OmAI Studio

- [ ] Complete the six desktop workflows against the verified CLI after G-MVP and D9.

Use the CLI for engine operations. Run `flutter analyze` and `flutter test` for each approved Studio change and compare results with the corresponding CLI actions.

<a id="t-stu-01"></a>

### STU-01 — Build the desktop CLI bridge

**Start after** STU-00, CLI-01 · **Gates** G0, G-MVP, D9

Launch the verified local CLI through the versioned process bridge. Test version negotiation, malformed output, cancellation, missing executables and clean shutdown without orphaning a child process.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-stu-02"></a>

### STU-02 — Prepare datasets in Studio

**Start after** STU-01 · **Gates** G0, G-MVP, D9

Route import, splits and tokenization through the CLI. Verify counts and manifest identities on synthetic input and show actionable path, encoding and split errors without exposing raw records.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-stu-03"></a>

### STU-03 — Configure a model in Studio

**Start after** STU-01 · **Gates** G0, G-MVP, D9

Expose supported presets and validate edits with the CLI. Compare parameter counts and saved configurations with CLI output. Reject incompatible dimensions and unsupported options before training.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-stu-04"></a>

### STU-04 — Monitor, cancel and resume training

**Start after** STU-02, STU-03 · **Gates** G0, G-MVP, D9

Display committed steps, loss, evaluation and timing from C11 events. Interrupt a run mid-step, test write failure and contention, and resume only from a verified checkpoint. Confirm final status against the CLI and check for orphaned processes.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-stu-05"></a>

### STU-05 — Browse and verify the model registry

**Start after** STU-01 · **Gates** G0, G-MVP, D9

Display model lineage and integrity through registry commands. Test import and export with a valid bundle, a tampered archive and an incompatible version. Keep failed imports out of the usable model list.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-stu-06"></a>

### STU-06 — Generate from a local model in Studio

**Start after** STU-01, STU-05 · **Gates** G0, G-MVP, D9

Select a verified model and expose the CLI sampling controls. Compare deterministic output with the same CLI request and test cancellation, limits and model-load failure offline.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

## Phase 5 · Optional extensions

- [ ] Close the explicitly selected scope after its tests, reviews and release decisions.

Each expansion needs its own approval. An empty selection leaves this phase inactive.

<a id="t-x-01"></a>

### X-01 — Accelerate generation with a key/value cache

**Optional** · **Start after** INF-01, CMP-05 · **Gates** G0, G-MVP, W5, X-01

Compare cached and uncached logits and deterministic tokens across context boundaries. Measure latency and peak memory. Verify cache invalidation on model and session changes.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-x-02"></a>

### X-02 — Evaluate RoPE and SwiGLU variants

**Optional** · **Start after** CMP-05, MDL-01 · **Gates** G0, G-MVP, W5, X-02

Version the new configurations. Check shapes, parameter counts, reference gradients and checkpoint compatibility. Re-run the original model fixtures unchanged.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-x-03"></a>

### X-03 — Fine-tune from a native bundle

**Optional** · **Start after** REG-01, TRN-01 · **Gates** G0, G-MVP, W5, X-03

Validate parent provenance and tokenizer compatibility, start a distinct run and preserve the original artifact. Compare held-out metrics before and after tuning and reject incompatible parent bundles.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-x-04"></a>

### X-04 — Compare models on frozen evaluation sets

**Optional** · **Start after** EVL-01 · **Gates** G0, G-MVP, W5, X-04

Fix split identities and metric definitions. Compare reports under identical evaluation settings, reject incomparable results and reproduce the comparison from recorded inputs.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-x-05"></a>

### X-05 — Bound automated hyperparameter search

**Optional** · **Start after** X-04 · **Gates** G0, G-MVP, W5, X-05

Freeze the held-out set and approved search space. Run each trial through the CLI, enforce time and trial limits, retain failures and replay the selected configuration without using the test set for selection.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-x-06"></a>

### X-06 — Validate mixed precision on GPU

**Optional** · **Start after** CMP-06 · **Gates** G0, G-MVP, W5, X-06, GPU-OK

Require an architectural decision and verified GPU parity. Compare FP16 training against the full-precision baseline, test overflow recovery and report convergence, throughput and peak memory within the approved budget.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

### Autonomous cells and changing neighborhoods

The long-term boundary keeps each OmNode usable offline with independent model and data ownership. Discovery, gossip, capability negotiation and distributed work must tolerate peers arriving, leaving and partitioning. Require human authorization through verified OmTrek contracts. Local operation must survive loss of any scheduler, root or parameter server. Never assume a global view or that arbitrary weights can be merged. Distributed training and inference remain optional future work.

<a id="t-x-07"></a>

### X-07 — Connect authorized OmTrek interfaces

**Optional** · **Start after** CLI-01 · **Gates** G0, G-MVP, W5, X-07

Map every operation to a verified, versioned contract and explicit human grant. Test isolation, revocation, idempotent retries, partition recovery and standalone operation. Deny access when identity, permission or contract evidence is missing.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

### Optional provider decisions

- **G-EXP-0** requires research, reviewed C18 and ADR-018, and architecture approval (D12a). **G-EXP-1** also requires G-MVP and authorization of dependencies and licenses (D12b), model revisions and hashes (D12c), installation and storage (D12d), and compute limits (D12e).
- **X-08-PASS** requires the accepted pilot to succeed. **G-EXP-2** requires a positive independent X-10 qualification. **G-EXP-3** adds the approved CLI extension (C16) and production scope (D12f). **G-EXP-4** requires a further independent regression review after X-09.
- Stop if isolation or resource monitoring fails. Keep model weights, caches and generated adapters out of source control. Preserve the native CPU workflow without Python.

<a id="t-x-08"></a>

### X-08 — Measure a bounded local LoRA pilot

**Optional** · **Start after** RSH-02, C18, ADR-018 · **Gates** G0, G-MVP, G-EXP-0, G-EXP-1, D12a, D12b, D12c, D12d, D12e

Freeze the authorized provider, model hashes and disjoint synthetic splits. Enforce time, memory and step limits. Verify C18 framing, offline behavior, cancellation and adapter reload. Report baseline and tuned loss, resource use and failures. Only an accepted positive result opens X-08-PASS.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-x-10"></a>

### X-10 — Reproduce and qualify the provider independently

**Optional** · **Start after** X-08 · **Gates** G0, G-MVP, G-EXP-0, G-EXP-1, D12a, D12b, D12c, D12d, D12e, X-08-PASS

Have a non-author reconstruct each candidate combination and reproduce X-08 from frozen inputs. Verify numerical tolerances, benchmark results, licensing, path safety and observed network isolation. Record a verdict for each combination. Incomplete evidence blocks X-09.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated

<a id="t-x-09"></a>

### X-09 — Expose qualified providers through the CLI

**Optional** · **Start after** X-10 · **Gates** G0, G-MVP, G-EXP-0, G-EXP-1, D12a, D12b, D12c, D12d, D12e, G-EXP-2, G-EXP-3, C16, D12f

Offer explicit local selection only for approved combinations. Fail closed when isolation or identity checks fail. Re-run the native suite with Python absent, verify the optional path separately and specify future Studio behavior. Require independent regression review at G-EXP-4 before release.

- [ ] Checks passed
- [ ] Independent review accepted
- [ ] Integrated
