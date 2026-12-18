# Native engine implementation guide

[Master task plan](../../../MASTER_TASK_PLAN.md) · [Decisions](../../decisions/DECISIONS.md) · [Contract status](../../contracts/CONTRACTS.md) · [Technical feasibility](FEASIBILITY.md)

This guide preserves the engineering requirements of the r5 design. The root roadmap tracks tasks and progress. The interfaces below are proposals and the acceptance checks describe work to demonstrate. No benchmark, model run or release is implied.

## The first complete workflow

A user brings local text, chooses a small model configuration, trains from random initialization, interrupts and resumes training, checks validation metrics, generates text and exports an inference bundle. A fresh process must load the bundle and reproduce the result without access to the training data. The native workflow must work on a Windows CPU with no network, Python, account, GPU or resident service.

```text
local text or JSONL → validated splits → train-only tokenizer → checked shards
                                                               ↓
model configuration → named parameters → compute program ← sampler
                                               ↓              ↓
                                     optimizer and trainer state
                                               ↓
                                      atomic checkpoint
                                       ↙             ↘
                              evaluation        inference bundle
                                                      ↓
                                              local generation
```

The proposed Go package graph follows [C1](CONTRACTS_V1_PROPOSAL.md#c1). D5 sets the module to `github.com/uset82/Omai_Engine`. `cmd/omai` wires real implementations and checks the consumer interfaces at compile time. The training and evaluation packages define the narrow token interfaces they consume. Only `internal/compute/gomlx` imports GoMLX. Host tensors, persisted files and the CLI stay independent of a particular compute graph.

## Foundation and build boundaries

- Review [C0–C16](../../contracts/CONTRACTS.md) and resolve every deferral before the [module foundation](../../../MASTER_TASK_PLAN.md#t-fnd-01). Start with standard-library host types, shape and overflow checks, finite F32 storage, explicit error identities and no engine dependency on a network service.
- Keep the CPU feasibility study separate from the root module. [CMP-01](../../../MASTER_TASK_PLAN.md#t-cmp-01) separates source inspection from the gated build, arithmetic checks and measurements. A favorable result is needed before adopting the backend.
- For [storage](../../../MASTER_TASK_PLAN.md#t-sto-01), resolve paths against explicit roots and reject traversal, links, junctions, reparse points and device paths. Prove containment on Windows. Stage on the same volume, flush, close and atomically publish. Inject faults before and after rename. Verify the previous complete artifact survives.
- [C9](CONTRACTS_V1_PROPOSAL.md#c9) reserves each heavy resource on the machine that owns it. Prove PowerShell and Go interoperate under contention, PID reuse, timeout and stale-owner recovery. A CLI training run acquires its own leases. A harness launching the CLI never acquires them again. Benchmark wrappers own leases for in-process tests. An expired deadline cannot evict a live owner.

## Data and tokenization

[Dataset import](../../../MASTER_TASK_PLAN.md#t-dat-01) records consent or provenance, byte digests, format and unit rules. Reject malformed UTF-8. Strip the leading BOM, normalize line endings, discard empty units and deduplicate exact units before the salted hash split. The split assignment must survive input reordering. Record first-occurrence order and hash the actual split files. Verify disjointness and reject empty evaluation splits unless explicitly permitted. Freeze the clock and run identifiers in byte-for-byte manifest tests.

Begin with the reversible byte tokenizer. Add [BPE](../../../MASTER_TASK_PLAN.md#t-tok-01b) with deterministic tie-breaking, Unicode class boundaries and no merge across chunks. Fit only on training data. Verify arbitrary byte round trips independently from lossy display decoding. Literal special-token text must encode as text. Write [shards](CONTRACTS_V1_PROPOSAL.md#c6) with the selected tokenizer identity and validate length, digest, token bounds and random read boundaries before feeding a sampler.

## Models and numerical evidence

[C7](CONTRACTS_V1_PROPOSAL.md#c7) defines parameter order, shapes, initialization and the decay mask. Validate model dimensions, divisibility, vocabulary and budget before allocation. Use a single parameter specification for graph variables, checkpoints and fixtures. Initialize named parameters on the host with deterministic, independent seeds. Count tied embeddings once.

1. Establish a baseline with [the bigram program](../../../MASTER_TASK_PLAN.md#t-cmp-02). The next token depends on one input token. Compute empirical conditional entropy independently from transition counts. Train on deterministic Markov data and compare the measured loss.
2. For the causal decoder, combine token and learned position embeddings, pre-normalized causal attention, residual connections, GELU-tanh feed-forward blocks, final RMSNorm and a tied or independent projection. Use numerically stable cross-entropy and mask `IgnoreIndex`. Perturbing later tokens must leave earlier logits unchanged. Padded and unpadded final logits must agree.
3. Generate [independent references](../../../MASTER_TASK_PLAN.md#t-ref-01) in float64 and float32 on CPU. Transpose linear weights explicitly for a reference that uses `[out, in]`. Cover extreme logits, masked targets, each operation, the full loss and every parameter gradient. Check at least 30 sampled coordinates per tensor when available using central differences in float64. Use reproducible sampling and include small tensors in full.
4. Proposed tolerances for review are forward `rtol=1e-4, atol=1e-5`, gradients `rtol=1e-3, atol=1e-5` and float64 difference relative error at most `1e-6`. Define behavior near zero before measuring. Deterministic CPU comparisons must be bitwise. Document any weaker guarantee and its scope.
5. [Optimizer references](../../../MASTER_TASK_PLAN.md#t-ref-02) cover global-norm clipping, three AdamW updates, weight-decay exceptions and warmup, horizon and post-horizon rates. Verify parameters, optimizer slots and applied step after every update. A fixed tiny batch should fall below 10% of initial loss in 300 steps. Reject non-finite loss or gradient norm without applying an update.

## Training, recovery and inference

For a sequence length `T`, take windows of `T+1` tokens at stride `T` and shift targets once. Shuffle training windows by seed and epoch. The sampler cursor, applied step, tokens seen and last learning rate advance together only after a successful update. Cancellation before an update leaves all state untouched. An update already applied must return success before the trainer observes cancellation. Emit a terminal event and checkpoint the last committed state.

[C12](CONTRACTS_V1_PROPOSAL.md#c12) binds the original training configuration, model, tokenizer, dataset, parameters, AdamW slots and sampler position. Keep the learning-rate horizon fixed across resumes. Reject truncated, oversized, overlapping or duplicate safetensors entries, unsupported dtypes, non-finite weights, hash mismatches and incompatible lineage. Fuzz the parser for at least 60 seconds locally and verify interoperability in both directions. A broken `latest` pointer can fall back only to a verified checkpoint with a warning.

[C13](CONTRACTS_V1_PROPOSAL.md#c13) evaluates sequential windows on validation or test splits. Count every target for cross-entropy and perplexity. Run a second pass masking special targets for bits per byte. Exercise the worked vector in C13. For [generation](CONTRACTS_V1_PROPOSAL.md#c14), test greedy ties, seeded top-k and top-p order, EOS, cancellation and transformer context truncation. The registry verifies every file before importing a bundle and omits optimizer state and source text. Weights may still memorize sensitive information.

## Native acceptance

[E2E-01](../../../MASTER_TASK_PLAN.md#t-e2e-01) and [E2E-02](../../../MASTER_TASK_PLAN.md#t-e2e-02) target a fresh local data root on Windows CPU. Exercise the built CLI with structured stdout and separate diagnostics. Check internal logits and gradients in Go tests because the CLI does not expose those values.

| ID | Required demonstration |
|---|---|
| AT-01 | Import local text, reproduce manifest and split hashes with fixed metadata, and reject invalid inputs with typed errors. |
| AT-02 | Initialize `small-1m` and verify 1,328,256 parameters at vocabulary 4,096. Recompute the count for a different vocabulary. |
| AT-03 | Reproduce the initialization hash for the same seed. Show that changing the seed changes the transformer weights. |
| AT-04 | Reduce `grammar_small` loss below half of `ln V`. Reach the empirical bigram entropy within 2%. |
| AT-05 | Validate C11 events and human-readable progress from real loss measurements. |
| AT-06 | Preserve the previous valid checkpoint on injected publication failure. Verify all file hashes. |
| AT-07 | Fix warmup at 4 and horizon at 20. Stop at step 10, resume to 20 by changing only the run limit and compare steps 11–20 with an uninterrupted run. Require identical deterministic losses, final parameters and optimizer state. |
| AT-08 | Re-evaluate the checkpoint and reproduce logged validation loss within `1e-6`. |
| AT-09 | Generate twice on deterministic CPU with a fixed seed. Verify identical outputs, EOS and token-limit stops. |
| AT-10 | Export, import and detect tampering. Compare greedy output against the source checkpoint and verify bitwise CPU logits via `TestBundleLogitsFreshProcess`. |
| AT-11 | Compare the integrated `tiny-test` program with independent references and finite differences using reviewed tolerances. |
| AT-12 | Audit network dependencies and repeat with connectivity denied, including an authorized outbound block when available. Report limits of coverage. |

Record exact inputs, revision, commands, devices, exit codes and untested cases. The default Go tests should run offline on CPU with small committed fixtures and no generator dependency. Keep end-to-end, GPU and benchmark suites separate. G-MVP also requires the [benchmark report](../../../MASTER_TASK_PLAN.md#t-ben-01) and [GPU parity report or documented skip](../../../MASTER_TASK_PLAN.md#t-cmp-06). A skipped experiment provides no GPU compatibility evidence.

## Studio and optional tracks

The [Studio design](../studio/UX_CONTRACT.md) maps user actions to the verified CLI. After G-MVP and the Flutter decision, the desktop bridge launches the local binary with argv, reads JSON Lines, handles cancellation and exposes actionable errors. Develop dataset, model, training, registry and inference screens against tested capabilities. Never invent a server or mock training completion.

The roadmap separates native bundle fine-tuning, KV caching, model variants, advanced evaluation, bounded configuration search and mixed precision. Each requires its own evidence and decision. The [external provider proposal](ADR_018_EXTERNAL_PROVIDERS.md) is independent of native acceptance. Python pilots cannot satisfy any native criterion.

## Independent cells

A future OmNode must remain useful as a local AI cell with disconnected peers. No permanent root, parameter server, scheduler or globally consistent membership view can be required. Treat discovery, capability negotiation and gossip as information exchange. An advertised capability grants no access to data or compute.

For [future OmTrek work](../../../MASTER_TASK_PLAN.md#t-x-07), keep model ownership, dataset custody and authorization local. Any collaboration requires verified OmTrek contracts and explicit human authorization for the operation and its scope. Separate discovery from trust, expire stale advertisements and account for duplicate messages, peer churn, cancellation and partitions. Retain a local fallback, provenance and independent checkpoints. Reconnection must not overwrite local state. Distributed training or inference remains optional. Require evidence of compatible models, tokenizers, objectives, update semantics and rights before considering an aggregation method. Arbitrary weights cannot be assumed mergeable. Until these interfaces exist, [C17](CONTRACTS_V1_PROPOSAL.md#c17) fails closed.

See the [cell architecture study](../../../lanes/codex/plan/ROOTLESS_CELLS.md) for research sources and partition tests.
