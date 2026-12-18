# RSH-02 · Optional local fine-tuning providers

**Research snapshot · revision 2 · 2026-12-18**

OmAI's native Go/GoMLX engine remains the baseline for training, checkpointing and inference. Python-based adaptation is a separate post-MVP proposal. This review covers upstream source and package metadata. It supplies no dependency approval, model files, install, provider execution, training result or performance measurement.

## 1. Candidates for a future decision

The target for this comparison is Windows x64 with an 8 GiB NVIDIA Turing GPU, compute capability 7.5. Support must be demonstrated on the actual target before adoption.

| Profile | Proposed configuration | Evidence and remaining question |
|---|---|---|
| F1 | Transformers 5.27.1, PEFT 0.22.0 and torch 2.10.0+cu130 or 2.14.1+cu130 | Preferred first candidate for review. Avoids Triton. Verify the exact wheel set, advisory status, attention backend and offline behavior. |
| F0 | PEFT with the U1 Transformers and torch versions | Possible matched control. Carries older dependency risks. |
| U1 | Unsloth 2026.12.10, Zoo 2026.12.8, torch 2.6.0+cu126, triton-windows 3.2.0.post19 or post21, Transformers 4.57.6 | Separate, conditional comparison only. Resolve older advisories, kernel compatibility, packaging and licensing. |
| U2 | Unsloth using the documented torch 2.10 and Triton 3.6 combination | The documented Triton target excludes compute capability 7.5. Reject this accelerated configuration for the proposed target. |
| U3 | Unsloth without Triton | Import stubs do not establish a working training step. Evidence is insufficient. |
| U4 | Linux via WSL2 | Same GPU architecture constraint. A separate environment and qualification would be needed. |

The [source index](SOURCES.md) identifies the revisions examined and limits of the evidence. The [candidate matrix](DEPENDENCY_MATRIX.md) records exact wheel names, declared hashes, conditional requirements and dated advisory results. The CPython distribution remains unresolved. No automatic provider substitution is proposed.

## 2. Architecture and compatibility

The inspected [Unsloth source](https://github.com/unslothai/unsloth/tree/cc16f356560fcfd1806fe5da3118bec0f965f370) routes Qwen2 through a patched model class. Import and model setup can replace forward methods, execute generated Python and attach fused implementations for LoRA, normalization, rotary embeddings and cross-entropy. This expands the code that must be trusted at runtime. A local model and `trust_remote_code=False` do not remove those library behaviors. Keep the candidate behind the C18 worker boundary and outside the native process.

The inspected [Zoo package](https://github.com/unslothai/unsloth-zoo/tree/63b5210806012a3740130c08ce322c79860540cb) is a required part of U1. Source and published Unsloth metadata disagree about the dependency set. In particular the published declarations pull additional Windows packages even when the proposed experiment disables quantization. Resolve the complete set against the actual released artifact.

The [Triton 3.2 README](https://github.com/triton-lang/triton/tree/v3.2.0) included compute capability 7.0 and later. [Triton 3.3](https://github.com/triton-lang/triton/tree/v3.3.0) and the later versions inspected raise the listed minimum to 8.0. See the [backend change](https://github.com/triton-lang/triton/pull/5066) and [Turing support discussion](https://github.com/triton-lang/triton/pull/9970). The Windows PyTorch scripts include 7.5 as a build target. That observation cannot establish support for every optional kernel.

## 3. Bounded comparison design

Any pilot requires the native MVP gate, approved provider contracts, exact package and license decisions, model and tokenizer evidence, provisioning and storage authorization, a resource budget and enforced isolation. The [CLI extension](../../../lanes/antigravity/X-09/CLI_EXTENSION_PROPOSAL.md) follows successful independent reproduction. The [license inventory](LICENSE_INVENTORY.md) and [offline test proposal](OFFLINE_BEHAVIOR.md) cover separate risks.

- Use the [Qwen2.5-0.5B-Instruct candidate revision](https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct/tree/7ae557604adf67be50417f59c2c2f167def9a775) only after all file hashes are verified. Load a local, frozen FP16 base. Record the effective dtype and trainable parameter count.
- Apply rank-8 LoRA with alpha 16 to `q_proj` and `v_proj`, with zero dropout, no bias and no quantization. Use the same optimizer settings, seed 42, learning rate 0.0002, sequence length 128 and batch size one across arms. Stop after 20 updates or 600 seconds, whichever comes first.
- Use the [96-record synthetic fixture specification](PILOT_FIXTURE_SPEC.md) with 64 training examples, 16 validation examples and 16 for the final test. Freeze example order and score the response plus one EOS. Compare identical token streams and denominators.
- Track finite loss and gradients, wall and compute time, peak process-tree RAM, GPU usage, compile overhead and disk growth. Record the actual attention path. An upstream speedup claim cannot substitute for matched measurements.
- Verify `adapter_config.json` and `adapter_model.safetensors`, reload with the exact base in a fresh process and evaluate again. Provider outputs remain distinct from native checkpoints. Do not assume arbitrary adapter or model compatibility.

## 4. Resource estimates

These planning estimates use a 24-layer model with hidden width 896, 14 query heads and two key/value heads. The trainable count is `24 × 8 × ((896 + 896) + (896 + 128)) = 540,672`. Actual precision, allocator state, compiler work and driver overhead can change the peak.

| Item | Calculation | Estimate |
|---|---|---|
| Frozen FP16 weights | 494.0 M × 2 B | **988 MB (0.92 GiB)** |
| LoRA rank 8, α 16, `q_proj`+`v_proj`, 24 layers | q: 8·896+896·8 = 14,336 · v: 8·896+128·8 = 8,192 · ×24 | **540,672 trainable params (0.11 %)** · fp16 1.08 MB |
| Gradients | 540,672 × 2 B (fp16) | 1.08 MB |
| Optimizer states (AdamW) | 2 × 540,672 × 4 B (fp32 exp_avg, exp_avg_sq) | 4.3 MB |
| Logits (seq 128) | 128 × 151,936 × 2 B fp16 · +fp32 upcast for CE | 38.9 MB (+77.8 MB if upcast whole tensor) |
| Activations, gradient checkpointing on | 24 layer inputs × 128×896×2 B + one recomputed layer (~5 MB) | ≈ 15–40 MB |
| Activations, no checkpointing | ≈ 6–8 MB per layer × 24 | ≈ 150–200 MB |
| CUDA context + cuBLAS/cuDNN workspace (Windows WDDM) | context ~250–450 MB + workspaces | ≈ 450–700 MB |
| Allocator slack / fragmentation | 10–25 % of the above | ≈ 150–300 MB |
| **GPU peak, training (est.)** | sum | **≈ 1.7–2.3 GB · conservative 2.6 GB** |
| **GPU peak, inference only** | weights + logits + context | ≈ 1.5–1.8 GB |
| Host RAM (Python + torch + model load + tokenizer + datasets) | RSS after `import torch` ~0.4–0.6 GB · safetensors load ~1.0 GB · tokenizer ~0.1 GB | ≈ 1.5–2.5 GB peak |

Estimate approximately 5–6 GB of additional disk for F1 or 7–9 GB for U1. Maintain the 50 GB free disk reserve. Require 5,120 MiB free GPU memory before launch, cap GPU use at 4,096 MiB and host RAM at 8,192 MiB with another 4,096 MiB headroom. Acquire exclusive resource leases and allow a single heavy operation. Stop if containment, monitoring or the caps cannot be enforced.

## 5. Remaining evidence

Resolve wheel-to-source correspondence, the interpreter, tokenizer content hashes, native Windows wheel compatibility and all applicable advisory and license questions before provisioning. A later authorized pilot must test zero network attempts, fresh-process reload, cancellation and failure cleanup. A separate reviewer must reproduce the results before qualification. No claim of model quality, hardware fit or approval follows from this study.
