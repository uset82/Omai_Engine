# RSH-02 · Synthetic pilot fixture

**Specification only · 2026-12-18 · revision 2**

The [provider study](RSH_02_COMPATIBILITY.md) proposes this deterministic fixture to compare tokenization, masking, loss and adapter reload under matched settings. No examples, model artifacts or measured results are distributed here. Generation requires separate authorization, verified local model and tokenizer files and applicable resource controls. The simple cue tasks cannot support general model-quality claims.

## 1. Scope

| Property | Value |
|---|---|
| Schema version | **`pilot_fixture.v2`** (manifest `schema_version` · the record generation algorithm is unchanged from rev 1, so the SHA-256 `DOMAIN` string `omai-pilot-fixture-v1` stays) |
| Total examples | **96** |
| Splits | 64 train, 16 validation and 16 test. Use `test` consistently across filenames, manifests and C18. |
| Seed | **42** (decimal, fixed) |
| Task families | 2 — `route` (4 labels: `billing`, `technical`, `account`, `shipping`) and `classify` (2 labels: `positive`, `negative`) — **six labels total** |
| Per split | train: 32 route (8/label) + 32 classify (16/label) · validation: 8 route (2/label) + 8 classify (4/label) · test: 8 route (2/label) + 8 classify (4/label) |
| Language | English, ASCII printable only (so UTF-8 == ASCII · file still written as UTF-8 without BOM) |
| Size | Each rendered conversation ≤ **128 tokens** under the pinned Qwen2.5-0.5B-Instruct tokenizer (asserted at generation · reject, never truncate) |
| License | Original work (OmAI). No third-party text. |

## 2. Record schema

| Field | Type | Rules |
|---|---|---|
| `id` | string | `pilot-v1-{split}-{task}-{nn}` · `split` ∈ `train`/`validation`/`test` · `task` ∈ `route`/`classify` · `nn` = two-digit running index per `(split, task)` in slot order (`00`…`31` for train route and train classify · `00`…`07` for validation and test, both tasks) |
| `task` | string | `route` or `classify` |
| `split` | string | `train`, `validation` or `test` |
| `messages` | array of 3 objects | `system`, `user`, `assistant`, in that order, each `{role, content}` |
| `label` | string | Equals the `assistant` content · one of the task's labels |

Serialize each object using `json.dumps(obj, ensure_ascii=False, sort_keys=True, separators=(",", ":"))` and append one LF. Use UTF-8 without a BOM and reject blank lines. Apply the key ordering recursively.

## 3. Tasks

### 3.1 Route

Use this exact system message

`You are a request router. Reply with exactly one label: billing, technical, account, or shipping.`

| Label | Cue words (disjoint, case-insensitive whole-word match) | Sentence templates (`{ref}` substituted) |
|---|---|---|
| `billing` | `invoice`, `refund`, `charge`, `payment` | 1. `Please check invoice {ref} for the duplicate charge` · 2. `I need a refund for the payment on {ref}` · 3. `There is a charge on my invoice {ref}` · 4. `The payment for invoice {ref} was refunded twice` |
| `technical` | `error`, `crash`, `bug`, `traceback` | 1. `The export shows error {ref} after the update` · 2. `The app crash log references {ref}` · 3. `I found a bug in the export for {ref}` · 4. `The traceback for job {ref} is attached` |
| `account` | `password`, `username`, `profile`, `login` | 1. `I cannot change my password for profile {ref}` · 2. `Please update the username on profile {ref}` · 3. `My login for profile {ref} is locked` · 4. `The password reset for username {ref} never arrives` |
| `shipping` | `parcel`, `delivery`, `tracking`, `shipment` | 1. `Where is my parcel for shipment {ref}` · 2. `The delivery tracking for {ref} has not moved` · 3. `Please reschedule the delivery of parcel {ref}` · 4. `The shipment tracking code {ref} is unknown` |

Render the user message as `Message: {sentence}. Reference: {ref}.` and make the assistant content the label.

### 3.2 Classify

Use this exact system message

`You are a feedback classifier. Reply with exactly one label: positive or negative.`

| Label | Cue words (disjoint) | Sentence templates |
|---|---|---|
| `positive` | `great`, `excellent`, `helpful`, `reliable` | 1. `The support team was great on ticket {ref}` · 2. `The new dashboard is excellent and helpful` · 3. `The export tool is reliable for {ref}` · 4. `Setup was great and the docs were helpful` |
| `negative` | `broken`, `terrible`, `confusing`, `unreliable` | 1. `The support team was terrible on ticket {ref}` · 2. `The new dashboard is broken and confusing` · 3. `The export tool is unreliable for {ref}` · 4. `Setup was broken and the docs were confusing` |

Render the user message as `Feedback: {sentence}. Reference: {ref}.` and make the assistant content the label. For both tasks use case-insensitive whole-word matching. Reject any record lacking a cue of its label or containing a cue for a conflicting label in the same task.

## 4. Deterministic generation

Hash the UTF-8 bytes of each ASCII input. Use a decimal counter without leading zeros and zero-based indices.

```
SEED        = "42"
DOMAIN      = "omai-pilot-fixture-v1"
stream(i)   = SHA256(DOMAIN + "|" + SEED + "|" + str(i)).digest()     # 32 bytes, i = 0,1,2,...
draw(i, j)  = int.from_bytes(stream(i)[4*j : 4*j+4], "big")          # j = 0..7
```

| Order | Split | Task | Label | Slots | Index range `i` |
|---|---|---|---|---|---|
| 1 | train | route | billing | 8 | 0–7 |
| 2 | train | route | technical | 8 | 8–15 |
| 3 | train | route | account | 8 | 16–23 |
| 4 | train | route | shipping | 8 | 24–31 |
| 5 | train | classify | positive | 16 | 32–47 |
| 6 | train | classify | negative | 16 | 48–63 |
| 7 | validation | route | billing | 2 | 64–65 |
| 8 | validation | route | technical | 2 | 66–67 |
| 9 | validation | route | account | 2 | 68–69 |
| 10 | validation | route | shipping | 2 | 70–71 |
| 11 | validation | classify | positive | 4 | 72–75 |
| 12 | validation | classify | negative | 4 | 76–79 |
| 13 | test | route | billing | 2 | 80–81 |
| 14 | test | route | technical | 2 | 82–83 |
| 15 | test | route | account | 2 | 84–85 |
| 16 | test | route | shipping | 2 | 86–87 |
| 17 | test | classify | positive | 4 | 88–91 |
| 18 | test | classify | negative | 4 | 92–95 |

For slot `i`, choose the template at zero-based offset `draw(i, 0) % 4`. Form `ref` from `REF-` plus the first four uppercase hex digits of the stream. Substitute the reference in both the sentence and the message. Use a two-digit running index per split and task for the record ID.

Before writing any split normalize all user messages with NFKC, lowercase, collapsed whitespace and trimmed ends. Reject duplicate normalized messages, label conflicts and duplicate task-label-message triples across all 96 examples. Never redraw a failed slot.

### 4.1 Frozen batch order

Use one update per example with identical ordering across providers. For zero-based step `s` select group `s % 6` in the order below and add `floor(s / 6)` to the group's first training slot. The first six steps cover all labels. A time-limited run consumes only a prefix.

| Step | Label group | Slot | Step | Label group | Slot |
|---|---|---|---|---|---|
| 0 | route / billing | 0 | 10 | classify / positive | 33 |
| 1 | route / technical | 8 | 11 | classify / negative | 49 |
| 2 | route / account | 16 | 12 | route / billing | 2 |
| 3 | route / shipping | 24 | 13 | route / technical | 10 |
| 4 | classify / positive | 32 | 14 | route / account | 18 |
| 5 | classify / negative | 48 | 15 | route / shipping | 26 |
| 6 | route / billing | 1 | 16 | classify / positive | 34 |
| 7 | route / technical | 9 | 17 | classify / negative | 50 |
| 8 | route / account | 17 | 18 | route / billing | 3 |
| 9 | route / shipping | 25 | 19 | route / technical | 11 |

Store all 20 record IDs as `frozen_step_order`. Do not shuffle at runtime or train on validation or test data.

## 5. Tokenizer and chat-template identification

| Item | Value | Status |
|---|---|---|
| Model | `Qwen/Qwen2.5-0.5B-Instruct` | pinned |
| Revision | `7ae557604adf67be50417f59c2c2f167def9a775` | [S] |
| `model_type` / architecture | `qwen2` / `Qwen2ForCausalLM` | [S] config.json |
| `tokenizer_config.json` | 7,305 bytes, SHA-256 `5b5d4f65d0acd3b2d56a35b56d374a36cbc1c8fa5cf3b3febbbfabf22f359583` | [S] |
| `chat_template` (inside `tokenizer_config.json`) | 2,507 bytes, SHA-256 `cd8e9439f0570856fd70470bf8889ebd8b5d1107207f67a5efb46e342330527f` | [S] |
| EOS token | `<\|im_end\|>` (id 151645) | [S] tokenizer_config |
| PAD token | `<\|endoftext\|>` (id 151643) | [S] tokenizer_config |
| BOS token | none (`null`) | [S] tokenizer_config |
| `tokenizer.json` (7,031,645 B, git-blob oid `443909a6…`), `vocab.json` (2,776,833 B, oid `4783fe10…`), `merges.txt` (1,671,839 B, oid `20024bfe…`) | SHA-256 **not yet captured** — record at D12c in `manifest.json` · the git-blob `oid` is a Git object id, **not** SHA-256 of content | open (D12c) |
| Chat template semantics | ChatML-style: each message rendered as `<\|im_start\|>{role}\n{content}<\|im_end\|>\n` · with `add_generation_prompt=True` appends `<\|im_start\|>assistant\n` | [S] template text |

**Generator-time checks [P]:**
1. Load the tokenizer **only from the approved local model directory** (`local_files_only=True`), never from the Hub.
2. Assert `sha256(tokenizer.chat_template.encode("utf-8")) == cd8e9439…`.
3. **Request flat token IDs explicitly.** `transformers 5.27.1` defaults `apply_chat_template(..., tokenize=True)` to `return_dict=True` (a `BatchEncoding`), while `4.57.6` defaults to `return_dict=False` (a plain `list[int]`). Every call must pass **`return_dict=False`** (or unwrap `["input_ids"]`) and assert the result is a flat `list[int]`; the same requirement applies in the training/eval scripts on both stacks so F1, U1 and F0 compare identical ID lists.
4. Render each record with `tokenizer.apply_chat_template(record["messages"], tokenize=True, add_generation_prompt=False, return_dict=False)`. Assert `len(ids) <= 128`. If any record exceeds 128, generation **fails** (no silent truncation).
5. Record per-split token-length stats (min / max / mean), answer-token stats, supervised-token counts and the **split token-stream SHA-256** for `train`, `validation` and `test` in `manifest.json` (§7) — so two stacks can compare tokenization without shipping token ids.

## 6. Response-loss masking policy — `response_eos.v1` (aligned with C18)

The pilot supervises the assistant answer tokens and **exactly one final EOS**, and nothing else. This replaces the rev 1 rules (which trained on the trailing newline and forbade a masked tail — both are removed). [P]

**Per example (all calls pass `return_dict=False`, §5):**
- `prompt_ids = tokenizer.apply_chat_template(messages[:2], tokenize=True, add_generation_prompt=True, return_dict=False)`
  → system message + user message + `<|im_start|>assistant\n` (the assistant marker).
- `full_ids = tokenizer.apply_chat_template(messages, tokenize=True, add_generation_prompt=False, return_dict=False)`
  → the same prefix plus `{label}<|im_end|>\n` (template formatting after the EOS).
- `answer_ids = tokenizer(record["label"], add_special_tokens=False, return_dict=False)["input_ids"]` — the label tokens only (no EOS).
- **Assertions (generation fails on any violation):**
  1. **Exact prefix:** `full_ids[:len(prompt_ids)] == prompt_ids`.
  2. **Answer boundary unambiguous:** `answer_ids` is non-empty; `full_ids[len(prompt_ids) : len(prompt_ids)+len(answer_ids)] == answer_ids`; and the next token `full_ids[len(prompt_ids)+len(answer_ids)]` equals `eos_id` (`<|im_end|>`, 151645). Reject an ambiguous boundary.
  3. **Length:** `len(full_ids) <= 128` without truncation.
  4. **No answer tokens:** reject (`len(answer_ids) == 0` is an error).
- **Labels:** `labels = [-100] * len(full_ids)`; supervise exactly the indices
  `p … p + A` where `p = len(prompt_ids)` and `A = len(answer_ids)`:
  `labels[p : p + A + 1] = full_ids[p : p + A + 1]` — the `A` answer tokens plus the one EOS at index `p + A`.
- **Masked (`-100`):** the entire prompt (system message, user message, `<|im_start|>assistant\n` marker), any token **after** the EOS (the template's trailing `\n` / post-EOS formatting), and padding. The supervised block is contiguous `[p, p+A]`; there are `-100` values **before** it and **after** it (the tail after the EOS is legitimately masked).

**Padding and batching:**
- Pad to the batch maximum with `<|endoftext|>` (id 151643); `attention_mask = 0` on pad positions; `labels = -100` on pad positions.
- Batch size 1 for the pilot, so padding should not occur; the rule is stated for completeness.
- Validation and test use the same `response_eos.v1` masking.

**Shift and loss [P] — single shift only:**
- Causal shift happens **once**: logit position `i-1` predicts target `i` (`logits[..., :-1, :]` against `labels[..., 1:]`). HF `ForCausalLM` does this internally when `labels` is passed; if computing loss manually, shift once and **do not** shift again. With `ignore_index=-100`, no label smoothing.
- Per example (or per split aggregate): `sum_nats = Σ over supervised positions of NLL` using stable log-sum-exp; `supervised_tokens` = number of supervised positions; `cross_entropy_nats = sum_nats / supervised_tokens`.
- Metrics contract (C18): `supervised_tokens` positive integer; `sum_nats` finite nonnegative; aggregate in float64; the reported ratio must agree within `1e-9 × max(1, abs(expected))`. Reject if `supervised_tokens == 0`.
- Validation loss uses the 16 validation records with the same masking. The 16 test records are used **only** for final evaluation after reload (never for checkpoint selection or early stopping), and test bytes are withheld until then.
- Report per step: loss (`cross_entropy_nats`), `supervised_tokens`, finiteness, gradient norms; and a structural check that in every sequence the supervised indices are exactly `[p, p+A]` with all other labels `-100`.

## 7. Proposed manifest

A generated dataset would include `train.jsonl`, `validation.jsonl`, `test.jsonl` and `manifest.json`. This example includes unfilled placeholders. Empty hashes and zero counts must fail validation.

```json
{
  "schema_version": "pilot_fixture.v2",
  "spec": "omai-pilot-fixture-v1",
  "seed": 42,
  "mask_policy": "response_eos.v1",
  "split_policy": "fixed_fixture.v1",
  "eos_token_id": 151645,
  "pad_token_id": 151643,
  "counts": {"train": 64, "validation": 16, "test": 16},
  "files": {
    "train.jsonl":      {"sha256": "<filled at generation>", "bytes": 0},
    "validation.jsonl": {"sha256": "<filled at generation>", "bytes": 0},
    "test.jsonl":       {"sha256": "<filled at generation>", "bytes": 0}
  },
  "combined_sha256": "<sha256 of train.jsonl bytes || validation.jsonl bytes || test.jsonl bytes>",
  "model": {"id": "Qwen/Qwen2.5-0.5B-Instruct", "revision": "7ae557604adf67be50417f59c2c2f167def9a775"},
  "tokenizer_config_sha256": "5b5d4f65d0acd3b2d56a35b56d374a36cbc1c8fa5cf3b3febbbfabf22f359583",
  "chat_template_sha256": "cd8e9439f0570856fd70470bf8889ebd8b5d1107207f67a5efb46e342330527f",
  "tokenizer_files_sha256": {"tokenizer.json": "<D12c>", "vocab.json": "<D12c>", "merges.txt": "<D12c>"},
  "token_stats": {"train": {"min": 0, "max": 0, "mean": 0.0}, "validation": {}, "test": {}},
  "answer_token_stats": {"min": 0, "max": 0},
  "supervised_token_counts": {"train": 0, "validation": 0, "test": 0},
  "split_token_stream_sha256": {"train": "<sha256>", "validation": "<sha256>", "test": "<sha256>"},
  "frozen_step_order": ["<20 record ids, in the §4.1 order>"],
  "recipe_sha256": "<sha256 of generator source at generation>",
  "generator": {"path": "scripts/gen_unsloth_pilot_fixture.py", "sha256": "<at generation>", "commit": "<at generation>"}
}
```

**Hashing definitions [P]:**
- `files[<name>].sha256` = SHA-256 of the exact JSONL file bytes (this is the `sha256` that C18 `adapter_plan.v1` `dataset.splits.<train|validation|test>` expects, with `units` = record count and `bytes` = byte count).
- `combined_sha256` = SHA-256 of the byte concatenation `train.jsonl || validation.jsonl || test.jsonl` in that order (no separators) — maps to C18 `dataset.source_sha256`.
- `recipe_sha256` (C18 `dataset.recipe_sha256`) = SHA-256 of the generator source file (or of this spec at the committing revision); recorded at generation.
- **Split token-stream hash** `split_token_stream_sha256[split]` = SHA-256 over the concatenation, in file order, of `struct.pack("<I", token_id)` for every token id of `full_ids` for every record in that split (the `apply_chat_template(..., add_generation_prompt=False, return_dict=False)` rendering). Stored per split for `train`, `validation`, `test` so two stacks can compare tokenization byte-for-byte without shipping token ids.
- `supervised_token_counts[split]` = total number of supervised positions (`A + 1` per example) over the split, which must equal across F1/U1/F0 for the same tokenizer.

## 8. Acceptance

Verify the counts, cue rules, uniqueness, slot order, token limits, prefix and EOS assertions for every example. Require identical JSONL bytes and digests on independent runs. Compare flat token sequences and supervised-token counts across candidate stacks before comparing any loss. Check every hash against the exact file bytes. Reserve the test split for final evaluation after reload.
