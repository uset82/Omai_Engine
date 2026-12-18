# Native engine contract proposals

[Contract status](../../contracts/CONTRACTS.md) · [Engineering guide](MASTER_TASK_PLAN.md) · [Review task](../../../MASTER_TASK_PLAN.md#t-con-01)

C0 through C16 describe the proposed v1 interfaces for the native engine. C17 awaits verified external specifications. The final section maps C18 onto this boundary. A proposal defines what implementations must demonstrate for review. It makes no claim about features currently available.

The Go fragments describe type shapes and function signatures. JSON examples show field layout. Placeholder hashes, counts, dates and example paths must be replaced with verified values when constructing test data. Treat architecture labels such as `ctd` in the sizing table as shorthand only. Use the exact schema identifiers in persisted files.

The [contract index](../../contracts/CONTRACTS.md) lists consumers and review questions. Any breaking change to a frozen version requires a new version identifier, a migration decision and consumer review.

<a id="c0"></a>

## C0 — Global conventions

1. **JSON** — `snake_case` keys. Every persisted document has a top-level `"schema_version": "<name>.v<N>"`. Files are UTF-8 without a BOM.
2. **Strict readers** — engine readers decode with `DisallowUnknownFields`. They reject an unknown `schema_version` with a typed error and never guess.
3. **Hashes** — lowercase hex SHA-256 (64 characters). A file's hash is computed over its exact stored bytes.
4. **Time** — RFC 3339 UTC with a `Z` suffix.
5. **Paths in persisted manifests** — relative, `/`-separated, and resolved against the artifact's own directory. Absolute host paths, user names and raw corpus text are forbidden in any manifest, event or error message.
6. **IDs** — `^[a-z0-9_]{1,64}$` with the prefixes `ds_`, `tok_`, `mdl_`, `run_`, `ckpt_` and `bnd_`.
7. **Binary** — little-endian. Tensors are row-major. Linear weights have shape `[in, out]` (`y = x · W`). PyTorch `nn.Linear` stores `[out, in]`, so reference generators transpose explicitly.
8. **Floating point** — v1 persists `float32` only. JSON metrics are finite numbers. NaN and Inf are never written. A non-finite value produces a typed error or event.
9. **Serialization safety** — no pickle, no code, no plugins. Formats are JSON, raw little-endian token arrays and `safetensors` (C12) only.

<a id="c1"></a>

## C1 — Go module, package map and dependency rules

- **Module** — `github.com/uset82/Omai_Engine` (D5). Preserve the case and underscore. Target Go `1.27.x` with `CGO_ENABLED=0` for the native CPU build.
- **Import direction.** An arrow permits a dependency in its indicated direction. Upward imports are forbidden.

```text
cmd/omai ─────────► every internal package (composition root)
internal/train ───► compute, model, checkpoint, eval, tensor, storage   (tokens via train/data.TokenSource)
internal/eval ────► compute, tensor                                      (tokens via eval.TokenSource, eval.Vocab)
internal/inference► compute, tokenizer, tensor
internal/registry ► checkpoint, model, tokenizer, storage
internal/checkpoint► model, tensor, storage
internal/compute ─► model, tensor                  (interfaces only; NO GoMLX import)
internal/compute/gomlx ► compute, model, tensor, github.com/gomlx/*
internal/dataset/shards ► tokenizer, storage
internal/dataset ─► storage
internal/tokenizer► storage
internal/model ───► tensor
internal/lease, internal/storage, internal/tensor ► standard library only
```

- **Rule 1** — only `internal/compute/gomlx/**` may import `github.com/gomlx/...`.
- **Rule 2** — every other package uses the standard library only. A new third-party dependency needs an ADR and is added through a reviewed `go.mod` change.
- **Rule 3** — no engine package performs network I/O. Product code does not import `net/http` (checked by `E2E-02`).
- **Rule 4** — test doubles are allowed only in `_test.go` files and must do real arithmetic. Product code paths never return canned results.
- **Rule 5 (consumer-side interfaces)**
  - `train/data.TokenSource`, `eval.TokenSource` and `eval.Vocab` are declared by the packages that use them, as subsets of `shards.Reader` (C6) and `tokenizer.Tokenizer` (C5).
  - `cmd/omai` wires the real implementations in, and holds the compile-time assertions and the conformance test (CLI-01). Train and eval therefore build and test before the dataset and tokenizer packages exist.
  - Only `cmd/omai` acquires resource leases (C9). Library packages never do.

<a id="c2"></a>

## C2 — Shared host types (`internal/tensor`)

```go
package tensor

type DType string

const (
    Float32 DType = "float32"
    Float16 DType = "float16" // reserved: rejected in v1
    Float64 DType = "float64" // test-only (finite differences)
    Int32   DType = "int32"
)

// HostTensor is a host-resident float32 tensor (all v1 persisted tensors are float32).
type HostTensor struct {
    Name  string
    Shape []int
    Data  []float32 // len(Data) == product(Shape)
}
func (t HostTensor) NumElements() int
func (t HostTensor) Validate() error // shape > 0, len match, finite values

// Batch is one training/eval batch: Inputs[b*T+t], Targets = Inputs shifted by one.
type Batch struct {
    B, T    int
    Inputs  []int32
    Targets []int32 // IgnoreIndex entries contribute no loss
}
const IgnoreIndex int32 = -1

// OptimizerState holds AdamW state. Slots: "<param>.adam_m", "<param>.adam_v".
type OptimizerState struct {
    Kind  string // "adamw"
    Step  int64  // number of applied updates
    Slots []HostTensor
}
```

<a id="c3"></a>

## C3 — Data root and storage primitives (`internal/storage`)

- **Data root resolution** — `--data-root`, then `OMAI_DATA_ROOT`, then `%USERPROFILE%\OmAI` (Windows) or `$HOME/OmAI`.

```text
<data_root>/
  datasets/<dataset_id>/dataset_manifest.json
  datasets/<dataset_id>/splits/{train,validation,test}.jsonl
  datasets/<dataset_id>/tokens/<tokenizer_id>/{train,validation,test}.tokens(.json)
  tokenizers/<tokenizer_id>/{tokenizer_manifest.json, tokenizer.json}
  runs/<run_id>/{run.json, events.jsonl, latest, checkpoints/<checkpoint_id>/...}
  registry/{index.json, bundles/<bundle_id>/...}
  tmp/                       # staging, always on the data-root volume
```

- **Approved import roots** — a dataset input must resolve (after `EvalSymlinks`) inside an explicitly approved `--root`. Reject `..` segments, symlinks, junctions or reparse points inside the root, device paths (`\\.\`, `\\?\`) and UNC paths. Path comparison is case-insensitive on Windows.
- **Atomic file write** — write `<name>.tmp-<pid>-<rand>` in the same directory, `fsync`, close, then rename. On Windows, retry `ERROR_SHARING_VIOLATION` and `ERROR_ACCESS_DENIED` (antivirus) up to 10 times within 2 s.
- **Atomic directory publish** — stage in `<parent>/.staging-<rand>/`, `fsync` every file, then rename to a final name that must not already exist.
- **Disk reserve** — refuse a write when the projected free space on the volume would drop below `min_free_disk_gb` (default 50).

```go
package storage
func ResolveDataRoot(flagValue string) (string, error)
func WithinRoot(root, path string) (string, error) // ErrPathOutsideRoot, ErrReparsePointRejected
func WriteFileAtomic(path string, data []byte) error
func WriteFileAtomicFrom(path string, write func(io.Writer) error) (sha256Hex string, n int64, err error)
func NewStagingDir(parent string) (string, error)
func PublishDirAtomic(staging, final string) error // ErrAlreadyExists
func SHA256File(path string) (sha256Hex string, n int64, err error)
func CheckFreeSpace(path string, needBytes, reserveBytes int64) error // ErrInsufficientDisk
```

<a id="c4"></a>

## C4 — `dataset_manifest.v1`

```json
{
  "schema_version": "dataset_manifest.v1",
  "dataset_id": "ds_synthetic_grammar_001",
  "created_at_utc": "2026-12-18T00:00:00Z",
  "source": {
    "origin_type": "synthetic",
    "license_or_consent": "user_owned_local",
    "files": [{ "name": "grammar_small.txt", "bytes": 204800, "sha256": "<64-hex>" }]
  },
  "import": {
    "format": "text",
    "jsonl_field": "",
    "unit": "paragraph",
    "normalizer_version": "utf8_bomstrip_lf.v1",
    "dedup_policy": "unit_exact_sha256_pre_split",
    "split_policy": "sha256_bucket.v1",
    "split_salt": "omai.split.v1",
    "split_ratios": { "train": 0.9, "validation": 0.05, "test": 0.05 }
  },
  "raw_content_sha256": "<64-hex over raw files concatenated in name order>",
  "stats": { "units_total": 0, "units_empty_dropped": 0, "units_duplicate_dropped": 0 },
  "splits": {
    "train":      { "file": "splits/train.jsonl",      "units": 0, "bytes": 0, "sha256": "<64-hex>" },
    "validation": { "file": "splits/validation.jsonl", "units": 0, "bytes": 0, "sha256": "<64-hex>" },
    "test":       { "file": "splits/test.jsonl",       "units": 0, "bytes": 0, "sha256": "<64-hex>" }
  }
}
```

- **Enums**
  - `origin_type` — `synthetic` or `user_local`.
  - `format` — `text` or `jsonl`. `jsonl_field` is required for `jsonl`.
  - `unit` — `file`, `paragraph` (split on blank lines), `line` or `jsonl_record`.
- **Normalizer `utf8_bomstrip_lf.v1`** — reject invalid UTF-8 (no lossy repair), strip a leading BOM, convert CRLF and lone CR to LF, then drop units that are empty after trimming. No Unicode normalization in v1.
- **Split `sha256_bucket.v1`** — `u` = the first 8 bytes of `SHA-256(split_salt ‖ 0x00 ‖ unit_text)`, read big-endian, and `r = u / 2^64`. A unit goes to `train` if `r < train`, to `validation` if `r < train + validation`, and to `test` otherwise. The result does not depend on input order.
- **Split files** — JSONL with one `{"text": "..."}` per unit, in first-occurrence order.
- **Invariants** — dedup happens before the split, so no unit text appears in two splits. If `validation` or `test` ends up empty, return `ErrSplitTooSmall` unless `--allow-empty-splits` is set.

```go
package dataset
type ImportOptions struct {
    Root, Input, Format, JSONLField, Unit, DatasetID string
    Ratios      SplitRatios
    MaxBytes    int64 // default 1 GiB
    OriginType  string
    LicenseOrConsent string
}
func Import(ctx context.Context, dataRoot string, opts ImportOptions) (Manifest, error)
func Load(datasetDir string) (Manifest, error) // verifies split hashes
func Units(datasetDir, split string) iter.Seq2[string, error]
```

<a id="c5"></a>

## C5 — `tokenizer_manifest.v1` and the Tokenizer API

```json
{
  "schema_version": "tokenizer_manifest.v1",
  "tokenizer_id": "tok_bpe_4096_001",
  "algorithm": "byte_level_bpe",
  "pretokenizer": "unicode_class_split.v1",
  "base_vocab": 256,
  "num_merges": 3837,
  "vocab_size": 4096,
  "special_tokens": { "<|bos|>": 4093, "<|eos|>": 4094, "<|pad|>": 4095 },
  "tie_break": "lowest_pair_ids.v1",
  "model_file": "tokenizer.json",
  "model_sha256": "<64-hex>",
  "fitted_on": { "dataset_id": "ds_...", "split": "train", "split_sha256": "<64-hex>" },
  "created_at_utc": "2026-12-18T00:00:00Z"
}
```

- **ID layout** — bytes are `0..255`. Merge `i` creates ID `256+i`. The three special tokens follow the merges, in the order `<|bos|>`, `<|eos|>`, `<|pad|>`. The byte-level tokenizer (`num_merges = 0`) has `vocab_size = 259`.
- **`tokenizer.json`** — `{"schema_version":"bpe_model.v1","merges":[[a,b], ...]}`.
- **`unicode_class_split.v1`** — split text into maximal runs of one class from the list below.
  - letters (`\p{L}` and `\p{M}`),
  - numbers (`\p{N}`),
  - whitespace,
  - other.

  A single U+0020 directly before a letter or number run joins that run.
- **Training** — fit on the `train` split only. Count pairs within chunks only. Merge the most frequent pair and break ties by lowest `(a, b)`. Stop at `num_merges` or when no pair occurs at least twice. The manifest records the actual counts.
- **`Encode`** never emits special tokens. A literal `"<|eos|>"` in text is encoded as ordinary bytes.

```go
package tokenizer
type Tokenizer interface {
    Encode(text string) []int32
    DecodeBytes(ids []int32) ([]byte, error) // special ids decode to empty; out-of-range → ErrInvalidToken
    Decode(ids []int32) (string, error)      // invalid UTF-8 → U+FFFD (lossy, for display)
    TokenBytes(id int32) ([]byte, error)     // used for bits-per-byte
    VocabSize() int
    Special(name string) (int32, bool)       // "bos" | "eos" | "pad"
    Manifest() Manifest
}
func NewByteLevel() Tokenizer
func Train(ctx context.Context, units iter.Seq[string], opts TrainOptions) (Tokenizer, error)
func Save(dir string, t Tokenizer) (Manifest, error)
func Load(dir string) (Tokenizer, error)
```

<a id="c6"></a>

## C6 — `token_shard.v1`

- `<split>.tokens` is a raw little-endian `uint16` array, or `uint32` when `vocab_size > 65535`.
- Under `bos_unit_eos_concat.v1`, each unit becomes `[bos] + Encode(unit) + [eos]`, concatenated in split-file order.
- Example metadata for `<split>.tokens.json`

```json
{
  "schema_version": "token_shard.v1",
  "split": "train",
  "dtype": "uint16",
  "token_count": 0,
  "sha256": "<64-hex of the .tokens file>",
  "layout": "bos_unit_eos_concat.v1",
  "units": 0,
  "unit_bytes_total": 0,
  "tokenizer_id": "tok_...", "tokenizer_manifest_sha256": "<64-hex>",
  "dataset_id": "ds_...",   "dataset_manifest_sha256": "<64-hex>"
}
```

```go
package shards
type Reader interface {
    Manifest() Manifest
    Len() int64
    Read(off int64, dst []int32) error // bounds-checked; ids must be < vocab size
    Close() error
}
func Open(path string, vocabSize int) (Reader, error) // verifies size and sha256
func Write(ctx context.Context, path string, units iter.Seq2[string, error], tok tokenizer.Tokenizer, meta Meta) (Manifest, error)
```

<a id="c7"></a>

## C7 — `model_config.v1`, parameter naming and initialization

```json
{
  "schema_version": "model_config.v1",
  "model_id": "mdl_small_1m",
  "architecture": "causal_transformer_decoder",
  "vocab_size": 4096,
  "context_length": 128,
  "d_model": 128,
  "n_layers": 4,
  "n_heads": 4,
  "d_ff": 512,
  "norm_type": "rmsnorm",
  "norm_eps": 1e-5,
  "activation": "gelu_tanh",
  "positional_encoding": "learned",
  "tie_embeddings": true,
  "dropout": 0.0,
  "dtype": "float32",
  "init": { "algorithm": "pcg_sha256_normal.v1", "seed": 42, "std": 0.02, "residual_scaling": "gpt2" },
  "parameter_budget": { "min": 1000000, "max": 10000000, "enforce": "error" }
}
```

- **Architectures**
  - `causal_transformer_decoder`
    - Pre-norm blocks `x + Attn(RMSNorm(x))`, then `x + MLP(RMSNorm(x))`, then a final RMSNorm and the LM head. No biases.
    - With row vectors and `[in, out]` weights (C0 §7), `MLP(x) = GELU_tanh(x · W_in) · W_out`.
    - Attention uses `q = x · W_q` (likewise `k` and `v`), multi-head causal softmax scaled by `1/sqrt(d_head)`, and the output `concat(heads) · W_o`.
  - `bigram_lm`
    - Only `vocab_size`, `dtype` and `init` apply. `context_length` and the transformer fields must be omitted, and validation rejects them.
    - The logits at position `t` are row `inputs[t]` of `bigram.weight[V, V]`, so each prediction depends only on the current token.
    - It has no context window.
      - its sequence length comes from `training_config.seq_len`, with `1 ≤ seq_len ≤ 4096` (C10).
      - `NextTokenLogits` uses only the last token (C8).
      - generation never truncates (C14).
    - It is the baseline with a known optimum, used to validate the pipeline.
- **Enums in v1**
  - `norm_type` — `rmsnorm` only.
  - `activation` — `gelu_tanh` only.
  - `positional_encoding` — `learned` only (`rope` is reserved).
  - `dtype` — `float32` only (`float16` waits for a GPU precision ADR).
  - `dropout` — must be `0.0`.
- **Invariants**
  - `d_model % n_heads == 0`
  - `2 ≤ vocab_size ≤ 65536`
  - `2 ≤ context_length ≤ 4096` (transformer only, absent for `bigram_lm`)
  - `1 ≤ n_layers ≤ 48`
  - `parameter_budget.enforce` — `error` (default) or `warn`. Test presets use `warn`.
- **Parameter names and shapes.** This list is the stable order. Checkpoints and fixtures use exactly these names.

| Name | Shape | Init | Weight decay |
|---|---|---|---|
| `tok_emb.weight` | `[V, d]` | N(0, std) | yes |
| `pos_emb.weight` | `[T, d]` | N(0, std) | yes |
| `blocks.{i}.attn_norm.weight` | `[d]` | 1.0 | no |
| `blocks.{i}.attn.wq.weight` / `wk` / `wv` | `[d, d]` | N(0, std) | yes |
| `blocks.{i}.attn.wo.weight` | `[d, d]` | N(0, std/√(2L)) | yes |
| `blocks.{i}.mlp_norm.weight` | `[d]` | 1.0 | no |
| `blocks.{i}.mlp.w_in.weight` | `[d, d_ff]` | N(0, std) | yes |
| `blocks.{i}.mlp.w_out.weight` | `[d_ff, d]` | N(0, std/√(2L)) | yes |
| `final_norm.weight` | `[d]` | 1.0 | no |
| `lm_head.weight` (only when `tie_embeddings` is false) | `[d, V]` | N(0, std) | yes |
| `bigram.weight` (`bigram_lm` only) | `[V, V]` | 0.0 | no |

- With tied embeddings, `logits = RMSNorm_final(x) · tok_emb.weightᵀ`.
- **Init `pcg_sha256_normal.v1`** — let `s = SHA-256("omai.init.v1|" ‖ seed ‖ "|" ‖ name)`. Seed Go `math/rand/v2` PCG with `(s[0:8], s[8:16])` read big-endian. Each element is `float32(NormFloat64() · std_param)`, filled in row-major order. Initialization happens on the host, so every backend starts from identical weights.
- **Parameter count** — `V·d + T·d + L·(4d² + 2·d·d_ff + 2d) + d + (tie ? 0 : d·V)`. `bigram_lm` has `V²`.
- **Presets** (`vocab_size` is overwritten from the selected tokenizer)

| Preset | Arch | V | T | d | L | h | d_ff | Params |
|---|---|---|---|---|---|---|---|---|
| `tiny-test` | ctd | 32 | 8 | 16 | 2 | 2 | 64 | 6,864 |
| `bigram-byte` | bigram | 259 | – | – | – | – | – | 67,081 |
| `small-1m` | ctd | 4096 | 128 | 128 | 4 | 4 | 512 | 1,328,256 |
| `medium-6m` | ctd | 4096 | 256 | 256 | 6 | 8 | 1024 | 5,836,032 |

```go
package model
type Config struct { /* fields above */ }
type ParamSpec struct { Name string; Shape []int; InitStd float64; InitConst *float32; WeightDecay bool }
func ParseConfig(r io.Reader) (Config, error) // strict
func (c Config) Validate() error
func (c Config) ParamSpecs() []ParamSpec      // stable order (table above)
func (c Config) ParamCount() int64
func (c Config) MarshalCanonical() ([]byte, error) // bytes stored as model_config.json; hash = sha256(file)
func InitParams(c Config) ([]tensor.HostTensor, error)
func Preset(name string, vocabSize int) (Config, error)
```

<a id="c8"></a>

## C8 — Compute backend contract

```go
package compute

type DeviceKind string
const (CPU DeviceKind = "cpu"; CUDA DeviceKind = "cuda")

type Options struct {
    Backend        string       // "gomlx" in v1
    Device         DeviceKind   // requested
    AllowFallback  bool         // false: unavailable device → ErrDeviceUnavailable
    DType          tensor.DType // v1: tensor.Float32
    Threads        int          // 0 = backend default
    Deterministic  bool         // bitwise-repeatable CPU execution where supported
    MaxHostMemMB   uint64
    MaxDeviceMemMB uint64
}

type Backend interface {
    Name() string
    Version() string                                // pinned module versions
    Probe(ctx context.Context) (DeviceProbe, error)  // includes a verified tiny execution
    Compile(ctx context.Context, spec ProgramSpec) (Program, error)
    Close() error
}

// Open applies the device policy. It never falls back silently.
func Open(ctx context.Context, opts Options) (Backend, DeviceProbe, error)

type ProgramSpec struct {
    Model     model.Config
    BatchSize int
    SeqLen    int            // ≥ 1; ≤ Model.ContextLength for the transformer; ≤ 4096 for bigram_lm (no context_length)
    Optimizer *OptimizerSpec // nil → eval/inference-only program
}

type OptimizerSpec struct {
    Kind                           string // "adamw"
    Beta1, Beta2, Eps, WeightDecay float64
    GradClipNorm                   float64 // 0 disables
}

type Program interface {
    Spec() ProgramSpec
    ParamSpecs() []model.ParamSpec
    ImportParams(ctx context.Context, p []tensor.HostTensor) error // all names/shapes must match
    ExportParams(ctx context.Context) ([]tensor.HostTensor, error)  // ParamSpecs order
    ImportOptimizerState(ctx context.Context, s tensor.OptimizerState) error
    ExportOptimizerState(ctx context.Context) (tensor.OptimizerState, error)
    TrainStep(ctx context.Context, b tensor.Batch, lr float64) (StepResult, error)
    EvalLoss(ctx context.Context, b tensor.Batch) (LossResult, error)
    NextTokenLogits(ctx context.Context, tokens []int32) ([]float32, error) // len ≥ 1; transformer: len ≤ ContextLength; bigram_lm: uses tokens[len-1] only
    Close() error
}

type StepResult struct { Loss, GradNormL2 float64; Clipped bool; Tokens int; Step int64 } // Step = updates applied, after this one
type LossResult struct { SumNats float64; Tokens int } // over targets other than IgnoreIndex
```

- **`TrainStep` semantics**
  1. The loss is the mean cross-entropy (nats) over targets other than `IgnoreIndex`, computed with log-sum-exp stabilization.
  2. Clip by the global L2 norm when `GradClipNorm > 0`.
  3. Apply AdamW with `torch.optim.AdamW` semantics. Use `t = Step + 1` for the following update.
     - `m ← β1·m + (1−β1)·g`
     - `v ← β2·v + (1−β2)·g²`
     - `m̂ = m/(1−β1^t)` and `v̂ = v/(1−β2^t)`
     - `p ← p − lr·wd·p − lr·m̂/(√v̂ + ε)`

     Weight decay applies only where `ParamSpec.WeightDecay` is true.
  4. If the loss or the gradient norm is non-finite, return `ErrNonFinite` and apply no update.
  5. `lr` is computed by the host from the C10 schedule, using the run's frozen `lr_schedule.total_steps`. A program never derives it from `max_steps`. After `ImportOptimizerState`, the next update uses `t` = the imported `Step` + 1.
- **Shapes**
  - Shapes are fixed at compile time. A `Batch` with a different `B` or `T` returns `ErrShapeMismatch`.
  - For the transformer, `NextTokenLogits` may pad internally to `ContextLength`, and its result must equal the unpadded computation (the causal mask guarantees this).
  - For `bigram_lm`, `NextTokenLogits` accepts any length ≥ 1 and returns row `tokens[len-1]` of the table.
- **Determinism** — with `Deterministic=true` on CPU, identical state and inputs give bitwise-identical outputs. Otherwise the backend reports its tolerance (`BEN-01`/`CMP-05` measure it).
- **Cancellation** — the context is checked around each device execution.
  - An error wrapping `ErrCancelled` leaves the state unchanged. This includes parameters, optimizer state and `Step`.
  - Once the update has been applied, `TrainStep` returns its `StepResult` with a nil error, even if the context was cancelled in the meantime. The caller observes the cancellation afterwards.
  - So a step is either committed and reported, or not applied. It is never partial or ambiguous (the commit unit is in C10).
- **Fallback** — if CUDA is requested but unavailable and `AllowFallback` is set, then `ActiveDevice` is `cpu`, `FallbackActive` is true, `FallbackReason` is filled in, and the trainer emits `fallback_activated` (C11). Without `AllowFallback`, return `ErrDeviceUnavailable`. CUDA is only reported active after a real kernel has run on it.
- **Errors** (all usable with `errors.Is`) — `ErrBackendUnavailable`, `ErrDeviceUnavailable`, `ErrUnsupportedDType`, `ErrUnsupportedArchitecture`, `ErrShapeMismatch`, `ErrParamMismatch`, `ErrNonFinite`, `ErrOutOfMemory`, `ErrCancelled`.
- **`device_probe.v1`** (JSON form of `DeviceProbe`) — `schema_version`, `requested_device`, `active_device`, `backend_name`, `backend_version`, `fallback_active`, `fallback_reason`, `verified_execution`, `supported_dtypes`, `cpu_model`, `logical_cpus`, `total_ram_mb`, `available_ram_mb`, `gpu_name`, `gpu_driver_version`, `gpu_compute_capability`, `total_vram_mb`, `available_vram_mb`, `free_disk_mb`, `probed_at_utc`.

<a id="c9"></a>

## C9 — `resource_lease.v1`

- **Lock directory** — `$OMAI_LOCK_DIR`, or `<os.TempDir()>/omai-locks` (`%TEMP%\omai-locks` on Windows). It is machine-local and outside every repository.
- **Resources**
  - `gpu0`, exclusive for any CUDA work, including PyTorch on the GPU.
  - `cpu-bench`, exclusive for benchmarks, timed runs, and every `omai train` run that is not light (C16 defines a light run as 1–4 threads and `max_wall_seconds` ≤ 120).
- **One owner per run.** The process that does the work holds the lease according to the execution mode.
  - `omai train` for CLI runs (C16).
  - `scripts/with-lease.ps1` for in-process `go test` benchmark and GPU runs.

  A harness that starts `omai` holds no lease itself. A holder exports `OMAI_LEASE_HELD=<resource>[,<resource>]` to its children. Acquiring a resource that is already listed there fails immediately with `ErrNestedLease`, so a child never waits on its own parent.
- **Acquire (atomic publish)**
  1. Create `<lock_dir>/<resource>.lease.tmp-<lease_id>/` and write `owner.json` into it.
  2. Rename that directory to `<lock_dir>/<resource>.lease`. Success makes the caller the owner. A failed rename because the target exists means the resource is busy. RES-01 and RES-02 must prove on Windows, in both PowerShell and Go, that renaming onto an existing lease fails.
  3. Because `owner.json` is published together with the lease, a lease never exists without its owner record.

```json
{ "schema_version": "resource_lease.v1", "lease_id": "<32-hex random>", "resource": "gpu0", "agent": "example",
  "task_id": "CMP-06", "pid": 1234, "process_start_utc": "2026-12-18T09:59:58.123Z", "hostname": "<machine>",
  "acquired_at_utc": "2026-12-18T10:00:00Z", "max_duration_s": 1800, "expected_vram_mb": 3000,
  "expected_ram_mb": 4000, "command": "go test -tags gpu ./internal/compute/..." }
```

- **Liveness** — the owner is alive while a process with `pid` exists and its start time equals `process_start_utc`. A reused PID has a different start time.
- **Stale lease** — only when the owner is **not alive**.
  - When `acquired_at + max_duration_s` passes, `Status` reports an overdue lease. Record this in `leases.log` and alert the holder. Elapsed time alone cannot prove a process has died. Never evict a live owner.
- **Break** — a waiter that finds a stale lease renames it to `<resource>.lease.stale-<utc>-<lease_id>`, then acquires normally. A leftover `.tmp-*` directory may be removed once its creator is not alive.
- **Release**
  - The owner reads `owner.json` and proceeds only if its `lease_id` matches the handle it holds. It renames the lease to `<resource>.lease.released-<lease_id>`, then deletes that directory.
  - On a mismatch (its lease was broken, and a successor now holds the resource), it changes nothing and logs `release_skipped`. **An owner can never release a successor's lease.**
- **Log** — every acquire, release, break, overdue report and skipped release appends a JSON line to `<lock_dir>/leases.log`.
- **Policy**
  - Waiters poll every 2 s until their timeout and report the current holder.
  - Never hold `gpu0` while idle.
  - `max_duration_s` is capped at 7200 unless separately authorized.
  - Before taking `gpu0`, check that `nvidia-smi` reports free VRAM of at least `expected_vram_mb + 1024`.

<a id="c10"></a>

## C10 — `training_config.v1` and `trainer_state.v1`

```json
{
  "schema_version": "training_config.v1",
  "run_id": "run_20261218_001",
  "seed": 1234,
  "batch_size": 16,
  "seq_len": 128,
  "max_steps": 2000,
  "max_wall_seconds": 3600,
  "optimizer": { "kind": "adamw", "lr": 0.0006, "beta1": 0.9, "beta2": 0.95, "eps": 1e-8, "weight_decay": 0.1 },
  "lr_schedule": { "kind": "warmup_cosine", "warmup_steps": 100, "min_lr_ratio": 0.1, "total_steps": 2000 },
  "grad_clip_norm": 1.0,
  "eval": { "interval_steps": 200, "max_batches": 20, "split": "validation" },
  "checkpoint": { "interval_steps": 500, "keep_last": 3, "keep_best": true },
  "device": { "backend": "gomlx", "device": "cpu", "allow_cpu_fallback": false, "threads": 0, "deterministic": false },
  "limits": { "max_host_mem_mb": 8192, "max_device_mem_mb": 5000, "min_free_disk_gb": 50 },
  "log": { "interval_steps": 10 }
}
```

- **`seq_len`** — `T`, the training window length. `1 ≤ seq_len ≤ context_length` for the transformer. `1 ≤ seq_len ≤ 4096` for `bigram_lm`, which has no `context_length` (C7).
- **Frozen schedule horizon `lr_schedule.total_steps`**
  - It is resolved when the run is created (defaults to `max_steps`) and written into the run's stored config (C12).
  - It never changes on resume. Raising `max_steps` on resume extends training at `lr_min` without changing any earlier learning rate.
- **`warmup_cosine`** requires `0 ≤ warmup_steps < total_steps`. Any other combination is `invalid_config` (C16). Number updates from `t = 1` and use `lr_min = lr_max·min_lr_ratio`.
  - while `t ≤ warmup`, use `lr = lr_max·t/warmup`
  - while `warmup < t ≤ total_steps`, use `lr = lr_min + ½(lr_max − lr_min)(1 + cos(π·(t − warmup)/(total_steps − warmup)))`
  - after `total_steps`, use `lr = lr_min`

  The `constant` kind is also allowed.
- **Sampler `epoch_permutation.v1`**
  - Windows have length `T+1` and start at multiples of `T`, giving `N = ⌊(len−1)/T⌋` windows.
  - Epoch `e` uses a Fisher–Yates permutation seeded by PCG `(seed, e)`.
  - The cursor is `(epoch, position)`. It advances by exactly one batch when, and only when, the trainer commits a step.
  - Inputs are `window[0:T]` and targets are `window[1:T+1]`.
- **Commit unit** — a step is committed when `TrainStep` returns a nil error (C8).
  - The trainer then advances `step`, the sampler cursor (one batch), `tokens_seen` and `lr_last` together.
  - On `ErrCancelled` or `ErrNonFinite`, none of them advance.
  - On cancellation, the trainer saves a checkpoint at the last committed step and emits `run_cancelled` with that step. Resuming from that checkpoint feeds the next uncommitted batch exactly once.

```json
{ "schema_version": "trainer_state.v1", "run_id": "run_...", "step": 500, "tokens_seen": 1024000,
  "sampler": { "kind": "epoch_permutation.v1", "seed": 1234, "epoch": 0, "position": 8000, "windows_per_epoch": 12000 },
  "lr_last": 0.0005, "best_validation_loss": 2.31,
  "elapsed_train_ms": 0, "elapsed_wall_ms": 0, "training_config_sha256": "<64-hex>",
  "overrides": { "max_steps": 4000 } }
```

- `training_config_sha256` is the hash of the run's **original** stored `training_config.json` (C12).
- `overrides` lists only the resume-time changes C12 allows, for example a raised `max_steps`. The stored original is never rewritten.

<a id="c11"></a>

## C11 — `training_event.v1` (JSON Lines)

- **Common fields** — `schema_version`, `event_type`, `run_id`, `seq` (monotonic), `timestamp_utc`.
- **Event types**
  - `run_started` — `model_id`, `param_count`, `active_device`, `backend_name`, `backend_version`, `fallback_active`, `resumed_from_checkpoint_id`, `model_config_sha256`, `training_config_sha256` (the original stored config), `config_overrides` (resume-time changes, possibly empty), `dataset_manifest_sha256`, `tokenizer_manifest_sha256`.
  - `step_completed` — `step`, `max_steps`, `train_loss`, `learning_rate`, `grad_norm_l2`, `clipped`, `tokens_per_sec`, `ram_used_mb`, `vram_used_mb`, `elapsed_train_ms`, `elapsed_wall_ms`.
  - `eval_completed` — `step`, `split`, `cross_entropy_nats`, `perplexity`, `bits_per_byte`, `evaluated_tokens`.
  - `checkpoint_saved` — `step`, `checkpoint_id`, `path` (relative to the run directory), `bytes`, `duration_ms`.
  - `fallback_activated` — `requested_device`, `active_device`, `reason`.
  - `warning` — `code`, `message`.
  - `run_completed` — `step`, `reason` (`max_steps` or `max_wall_seconds`), `final_train_loss`, `final_validation_loss`.
  - `run_cancelled` — `step`, `checkpoint_id`.
  - `run_failed` — `step`, `error` (the C16 error object).

<a id="c12"></a>

## C12 — `checkpoint_manifest.v1`, safetensors profile and resume

```text
runs/<run_id>/checkpoints/ckpt_<run_id>_s<step:08d>/
  checkpoint_manifest.json   (written last)
  model_config.json
  training_config.json       (the run's original resolved config, byte-identical in every checkpoint of the run)
  weights.safetensors
  optimizer.safetensors      (omitted in weights-only exports)
  trainer_state.json
runs/<run_id>/latest          (text: checkpoint directory name, replaced atomically)
```

```json
{
  "schema_version": "checkpoint_manifest.v1",
  "checkpoint_id": "ckpt_run_20261218_001_s00000500",
  "run_id": "run_20261218_001",
  "step": 500,
  "created_at_utc": "2026-12-18T00:10:00Z",
  "engine_version": "0.1.0",
  "backend": { "name": "gomlx", "version": "<pinned>", "device": "cpu", "dtype": "float32" },
  "files": {
    "model_config":  { "path": "model_config.json",     "bytes": 0, "sha256": "<64-hex>" },
    "training_config": { "path": "training_config.json", "bytes": 0, "sha256": "<64-hex>" },
    "weights":       { "path": "weights.safetensors",   "bytes": 0, "sha256": "<64-hex>" },
    "optimizer":     { "path": "optimizer.safetensors", "bytes": 0, "sha256": "<64-hex>" },
    "trainer_state": { "path": "trainer_state.json",    "bytes": 0, "sha256": "<64-hex>" }
  },
  "lineage": { "dataset_manifest_sha256": "<64-hex>", "tokenizer_manifest_sha256": "<64-hex>", "training_config_sha256": "<64-hex>" },
  "resume": { "exact_resume_supported": true, "mode": "cpu_deterministic" }
}
```

- **Safetensors profile `omai_safetensors.v1`**
  - The layout starts with an 8-byte little-endian header length, then the JSON header, then the data.
  - The header is at most 16 MiB. v1 writes and reads only `F32`. Any other dtype returns `ErrUnsupportedDType`.
  - Offsets must be contiguous with no gaps or overlaps, with no duplicate names, and the file size must match exactly.
  - Weights must be finite.
  - `__metadata__` contains `format: "omai.v1"`, `kind: "weights"` or `"optimizer"`, and for optimizer files `optimizer_step`.
  - Optimizer tensors are named `<param>.adam_m` and `<param>.adam_v`.
- **Load** — verify the schema, every file hash and the lineage. If `latest` points to a missing or corrupt checkpoint, load the newest valid checkpoint and emit a `warning`. Never fail silently.
- **Resume**
  - Restore parameters, AdamW `m`, `v` and `step`, the sampler cursor and the schedule position.
  - `model_config` must match byte for byte.
  - The new training config is compared field by field with the checkpoint's stored **original** `training_config.json`, never with an earlier overridden copy.
    - It may differ only in `max_steps`, `max_wall_seconds`, `eval`, `checkpoint` and `log`.
    - `lr_schedule.total_steps` and every other field must match.
    - Any other change needs `--force-config-change`, which records a `warning`.
    - Accepted differences go into `trainer_state.overrides` and the `run_started` event. The stored original is copied unchanged into every later checkpoint of the run.
  - Require bitwise equality in CPU deterministic mode. Otherwise within the tolerance measured and recorded by `CMP-05`.
- **Resume-equivalence protocol** (used by TRN-01, AT-07 and REF-02's write-up). All three runs use the same seed, data and `lr_schedule` (`warmup_cosine`, `warmup_steps: 4`, `total_steps: 20`). The short warmup puts steps 5–20 on the cosine. A trainer that wrongly derived the horizon from `max_steps` would then give run A different learning rates from step 5 on, and B would not match C.

| Run | Configuration |
|---|---|
| A | `max_steps: 10`. It ends normally at step 10 with a checkpoint. |
| B | Resumes A's step-10 checkpoint with the same config except `max_steps: 20` |
| C | Runs 20 steps without interruption |

  B's losses for steps 11–20, and its final parameters and optimizer state, equal C's. They must match bitwise in CPU deterministic mode, otherwise within the CMP-05 tolerance. The cosine horizon is 20 in all three runs, so the learning rates match step for step.

<a id="c13"></a>

## C13 — `eval_report.v1`

```json
{ "schema_version": "eval_report.v1", "checkpoint_id": "ckpt_...", "checkpoint_manifest_sha256": "<64-hex>",
  "dataset_id": "ds_...", "split": "validation", "split_sha256": "<64-hex>", "tokenizer_id": "tok_...",
  "windows": 320, "evaluated_tokens": 40960, "evaluated_bytes": 163840,
  "cross_entropy_nats": 2.3456, "perplexity": 10.44, "bits_per_byte": 0.8467,
  "active_device": "cpu", "dtype": "float32",
  "numerical_tolerance_ref": "docs/validation/REFERENCE.md#eval",
  "eval_wall_ms": 1234, "created_at_utc": "2026-12-18T00:00:00Z" }
```

- **Windows**
  - Sequential windows of length `T+1` with stride `T` and non-overlapping targets, where `T` is the checkpoint's training `seq_len` (C10) for every architecture, including `bigram_lm`.
  - Take the first `max_batches·B` windows. The split may never be `train`.
- **Metrics** come from two `EvalLoss` passes over the same windows.
  - **Pass 1, all targets** — `cross_entropy_nats = SumNats / Tokens` and `perplexity = exp(CE)`.
  - **Pass 2, special targets masked** — every target that is a special token (`bos`, `eos`, `pad`, from `Vocab.Special`) is replaced by `IgnoreIndex`. Then `bits_per_byte = SumNats₂ / (ln 2 · Σ bytes)`, where `Σ bytes` sums `len(TokenBytes(id))` over the targets left unmasked.
  - `evaluated_tokens` is pass 1's `Tokens`, and `evaluated_bytes` is pass 2's `Σ bytes`.
- **Worked vector** (for review at CON-01, tests at EVL-01 and independent reproduction at REF-02). There are four targets. The last one is `eos`, which is special and has 0 bytes.

| Quantity | Target 1 | Target 2 | Target 3 | Target 4 (`eos`) |
|---|---|---|---|---|
| Nats | ln 2 | 2·ln 2 | 3·ln 2 | ln 2 |
| Bytes | 1 | 2 | 3 | 0 |

  Use these expected values for comparison.
  - `cross_entropy_nats` = 7·ln 2 / 4 = 1.2130075659799042.
  - `perplexity` = 2^1.75 = 3.3635856610148585.
  - `bits_per_byte` = 6·ln 2 / (ln 2 · 6) = 1.0.

  Use 1e-12 relative tolerance because `exp(CE)` and `2^1.75` differ in the last float64 digit.
- **API** — both the trainer's periodic eval and `omai eval` use `Evaluate`. Under C1 Rule 5, `shards.Reader` satisfies `TokenSource`, and `tokenizer.Tokenizer` satisfies `Vocab`. CLI-01 asserts both at compile time.

```go
package eval
type TokenSource interface { Len() int64; Read(off int64, dst []int32) error }
type Vocab interface {
    TokenBytes(id int32) ([]byte, error)
    Special(name string) (int32, bool)
}
type SplitInfo struct { DatasetID, Split, SplitSHA256, TokenizerID string } // from the C6 shard manifest, filled by the caller
func Evaluate(ctx context.Context, prog compute.Program, src TokenSource, split SplitInfo, vocab Vocab, opts Options) (Report, error)
```

<a id="c14"></a>

## C14 — `generate_request.v1` and `generate_response.v1`

```json
{ "schema_version": "generate_request.v1", "model_ref": "registry:bnd_... | checkpoint:<run_id>/<checkpoint_id>",
  "prompt": "Once upon", "max_new_tokens": 100,
  "sampling": { "strategy": "sample", "temperature": 0.8, "top_k": 40, "top_p": 0.95, "seed": 7 },
  "stop": { "on_eos": true } }
```

```json
{ "schema_version": "generate_response.v1", "model_ref": "...", "prompt_tokens": 3, "generated_tokens": 100,
  "output_text": "...", "output_token_ids": [], "stop_reason": "max_new_tokens",
  "context_truncated": false, "tokens_per_sec": 120.5, "active_device": "cpu", "deterministic": true, "sampling": {} }
```

- **Prompt** — the request is encoded as `[bos] + Encode(prompt)`.
  - For the transformer, when the sequence exceeds `context_length`, only the most recent tokens are kept and `context_truncated` is set to true.
  - `bigram_lm` has no context window. The program receives only the last token, and `context_truncated` is always false.
- **`stop_reason`** — `eos_token`, `max_new_tokens`, `cancelled` or `error`.
- **Sampling**
  - `greedy` picks the argmax, breaking ties by the lowest ID.
  - `sample` applies the sequence `logits/temperature` → top-k (ties by lowest ID) → softmax → top-p (descending probability, smallest set with cumulative probability ≥ p) → renormalize → inverse CDF using `u` from PCG `(seed, step)`.
  - **Identical output is guaranteed only for deterministic execution** — CPU with `deterministic: true` (C8, and the `--deterministic` flag in C16). Then the same seed, model, prompt and sampling settings give the same output.
  - Without deterministic execution, logits may differ within the backend tolerance, and near-ties can resolve differently.
  - The response records `deterministic`.

<a id="c15"></a>

## C15 — `model_bundle.v1` and `model_registry.v1`

```text
<data_root>/registry/bundles/<bundle_id>/
  model_bundle.json, model_config.json, weights.safetensors,
  tokenizer/tokenizer_manifest.json, tokenizer/tokenizer.json
```

```json
{ "schema_version": "model_bundle.v1", "bundle_id": "bnd_...", "created_at_utc": "...", "engine_version": "0.1.0",
  "model_id": "mdl_...", "param_count": 1328256,
  "files": [{ "path": "weights.safetensors", "bytes": 0, "sha256": "<64-hex>" }],
  "provenance": { "source_checkpoint_id": "ckpt_...", "run_id": "run_...", "training_steps": 2000,
                  "dataset_id": "ds_...", "dataset_manifest_sha256": "<64-hex>",
                  "license_or_consent": "user_owned_local", "final_validation_loss": 2.1 },
  "privacy_notice": "Model weights can memorize training data." }
```

- `registry/index.json` stores `schema_version` equal to `model_registry.v1` and a `bundles` array. Each entry carries `bundle_id`, `model_id`, `path`, `param_count`, `final_validation_loss`, `created_at_utc` and the `tags` array. Update the index by atomic replacement.
- Import verifies every file hash. A bundle carries no optimizer state, no dataset text and no absolute paths.

<a id="c16"></a>

## C16 — CLI surface, `error_envelope.v1` and exit codes (Studio bridge)

```text
omai probe          [--device cpu|cuda] [--json]
omai dataset import --root DIR --input PATH --format text|jsonl [--jsonl-field F] [--unit U] [--split 0.9,0.05,0.05] [--id ID]
omai dataset tokenize --dataset ID --tokenizer ID
omai dataset show   --dataset ID
omai tokenizer train --dataset ID --vocab-size N [--byte-level] [--id ID]
omai model init     --preset NAME|--config FILE --tokenizer ID [--out FILE]
omai train          --dataset ID --tokenizer ID --model-config FILE --train-config FILE [--resume latest|CKPT]
omai eval           --checkpoint REF --dataset ID [--split validation|test]
omai generate       --model REF --prompt TEXT [--max-new-tokens N] [--temperature X] [--top-k K] [--top-p P] [--seed S]
omai export         --checkpoint REF [--bundle-id ID]
omai registry       list | show ID | import DIR
global: --data-root DIR, --json, --log-level, --threads N, --device, --allow-cpu-fallback, --deterministic, --lease-wait SECONDS
```

- **`--json`** — stdout carries only JSON Lines (C11 events, a final result document, or C16 errors). Human-readable logs go to stderr.
- **`--deterministic`** — bitwise-repeatable CPU execution (C8). Combined with `--device cuda`, it is an `invalid_argument`. `omai train` records it in the run's config, and `omai generate` records it in the response (C14).
- **Leases (C9)** — `omai train` is the only lease owner for its own run.
  - It takes `cpu-bench` unless both conditions hold, with `threads` between 1 and 4 and `max_wall_seconds` ≤ 120. It takes `gpu0` for `--device cuda`.
  - A busy resource is waited for up to `--lease-wait` seconds (default 0). After that, the result is `lease_unavailable` (exit 4).
  - If the resource is already listed in `OMAI_LEASE_HELD` (a nested acquire), it fails immediately with `lease_unavailable` and `details.reason: "nested"`. It never waits on its own parent.
  - Test harnesses that start `omai` hold no lease themselves.
- **Errors**

```json
{ "schema_version": "error_envelope.v1",
  "error": { "code": "path_outside_root", "message": "input path is outside the approved root", "retryable": false, "details": {} } }
```

- **Error codes** — `invalid_argument`, `invalid_config`, `path_outside_root`, `unsupported_format`, `dataset_invalid`, `split_too_small`, `tokenizer_invalid`, `checkpoint_corrupt`, `checkpoint_incompatible`, `bundle_invalid`, `backend_unavailable`, `device_unavailable`, `out_of_memory`, `insufficient_disk`, `lease_unavailable`, `non_finite`, `cancelled`, `integration_unavailable`, `internal`.
- **Exit codes**

| Code | Meaning |
|---|---|
| 0 | Success |
| 1 | Internal error |
| 2 | Usage error |
| 3 | Validation |
| 4 | Resource (disk, memory, lease) |
| 5 | Device or backend |
| 6 | Non-finite |
| 7 | Integrity (corrupt or incompatible) |
| 130 | Cancelled |

- **Cancellation** — Ctrl+C (SIGINT) or `CTRL_BREAK_EVENT` cancels the context. Training then writes a checkpoint and a `run_cancelled` event before exiting with 130.

<a id="c17"></a>

## C17 — Future OmTrek integration

`PENDING_INVESTIGATION`. A standalone cell runs the local workflow without an OmTrek account, permanent root, scheduler or parameter server. Keep optional adapters behind `internal/integrations/**`. Until authorized specifications and verified human consent exist, a requested integration returns `ErrIntegrationUnavailable`. Do not invent OmNode, OmID, OmVFS or OmTrekOS protocols, signatures, endpoints, credentials or trust claims.

Peer discovery is distinct from permission to access a local dataset, model or compute resource. A cell can lose every peer and retain its local models and execution capability. The [engineering guide](MASTER_TASK_PLAN.md#independent-cells) describes the research questions behind this boundary.

<a id="c18"></a>

## C18 — Optional provider boundary

This mapping accompanies the [proposed architecture decision](ADR_018_EXTERNAL_PROVIDERS.md) and the [worker protocol](../../../lanes/codex/C18/PROTOCOL.md). It confers no execution authority. Native artifacts and provider artifacts have separate versions, readers and validation rules. Resolve extension fields against the [adapter profile](../../../lanes/codex/C18/ADAPTER_MANIFEST.md).

| Native surface | Extension | Invariant to test |
|---|---|---|
| C0 and C3 | `adapter_manifest.v1`, `registry/adapters/<adapter_id>/` and `runs/<evaluation_run_id>/adapter_eval.json` | The host validates hashes, file types, sizes, shapes and allowed dtypes under its own data root. Publish only verified, immutable files. A provider tensor may never silently enter a native F32 artifact. Keep the interpreter, environment and packages outside artifact storage. |
| C4 and C5 | `adapter_plan.v1` and `fixed_fixture.v1` | Retain source provenance. Deduplicate normalized instructions before sealing 64/16/16 records. C4 bucket ratios cannot guarantee these counts. Pin the external tokenizer, template, rendering procedure and input hashes independently. Withhold test bytes during training. |
| C8 and C9 | Host-managed child process | The Go host owns resource reservations. It acquires `cpu-bench` before `gpu0` when both are required. The child inherits `OMAI_LEASE_HELD` and cannot acquire or release the leases. Terminate and verify the whole tree before release in reverse order. |
| C10 and C11 | `worker_frame.v1` | The host checks request IDs, declared capabilities, sequence, deadlines and terminal state. Keep worker frames out of `events.jsonl`. Only validated facts can appear in a separate provider stream. |
| C12 | `peft_lora.v1` | The adapter depends on its exact base. Reject it in the native checkpoint reader. The pilot lacks native trainer state, optimizer moments and sampler cursor and makes no exact-resume claim. |
| C13 and C14 | `adapter_eval.v1` and external generation | Bind the base, adapter, tokenizer, template, split, provider and evaluator identities. Compare supervised token counts and summed loss using identical masks. Report determinism limits and compare probe IDs after fresh reload. Differences in tokenizer or masking invalidate direct native comparisons. |
| C15 | Base-dependent artifact | Reject an adapter presented as a native self-contained bundle. An explicit conversion would require a separate review, provenance record, precision checks and tests. |
| C16 | [Proposed CLI extension](../../../lanes/antigravity/X-09/CLI_EXTENSION_PROPOSAL.md) | Keep existing commands, exit meanings and JSON output stable. Only explicitly selected providers can run. Surface missing-provider and missing-base errors. Never install, fetch or switch silently. Studio talks to the Go CLI alone. |
| C17 | No delegated trust | A provider cannot authorize peer access to a model, dataset or machine. |

Use the [conformance cases](../../../lanes/codex/C18/CONFORMANCE.md) for negative tests. Native integration must continue to work when the optional environment is absent.
