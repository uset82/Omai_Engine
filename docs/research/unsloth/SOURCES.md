# RSH-02 · Public evidence index

**Source and metadata snapshot · 2026-12-18 · revision 2**

Read with the [compatibility report](RSH_02_COMPATIBILITY.md), [candidate wheels](DEPENDENCY_MATRIX.md), [license review](LICENSE_INVENTORY.md), [offline test design](OFFLINE_BEHAVIOR.md) and [synthetic fixture](PILOT_FIXTURE_SPEC.md). All revisions in these tables identify upstream sources. High confidence indicates a directly inspected file or response at the time of the study. Medium indicates an inferred correspondence. Low indicates an unverified documentation claim.

## 1. Primary pinned repositories

| # | Source | Canonical URL | Revision inspected | Files read | License at that revision | Confidence |
|---|---|---|---|---|---|---|
| S1 | Unsloth (`unslothai/unsloth`) | `https://github.com/unslothai/unsloth` | commit `cc16f356560fcfd1806fe5da3118bec0f965f370` (tag `v0.1.936-beta`, commit 2026-12-17T12:41:24Z) | `LICENSE`, `COPYING`, `pyproject.toml`, `README.md`, `install.ps1`, `install.sh` (tree only), `unsloth/__init__.py`, `unsloth/_gpu_init.py`, `unsloth/_cpu_init.py`, `unsloth/_version.py`, `unsloth/_auto_install.py`, `unsloth/import_fixes.py`, `unsloth/models/llama.py`, `unsloth/models/qwen2.py`, `unsloth/models/loader.py`, `unsloth/models/loader_utils.py`, `unsloth/models/_utils.py`, `unsloth/models/_triton_probe_kernel.py`, `unsloth/models/_windows_safetensors.py`, `unsloth/models/_transformers_minimum.py`, `unsloth/models/_plain_model_prep.py`, `unsloth/kernels/__init__.py`, `unsloth/kernels/fast_lora.py`, `unsloth/kernels/triton_launch.py`, `unsloth/kernels/moe/LICENSE`, `unsloth/_vendor/clef/LICENSE`, `unsloth/utils/attention_dispatch.py`, `unsloth/save.py`, `unsloth/tokenizer_utils.py`, `unsloth/chat_templates.py`, `studio/LICENSE.AGPL-3.0` | Apache-2.0 (`unsloth/*`, `tests/*`, `scripts/*`) with AGPL-3.0 `unsloth_cli/*`, `studio/*`, `unsloth/kernels/moe/*` · repo `COPYING` AGPL-3.0 | High (files) · Medium (commit ↔ wheel mapping, §7) |
| S2 | Unsloth Zoo (`unslothai/unsloth-zoo`) | `https://github.com/unslothai/unsloth-zoo` | commit `63b5210806012a3740130c08ce322c79860540cb` (2026-12-17T12:29:39Z) · `unsloth_zoo/_version.py` = `"2026.12.8"` | `pyproject.toml`, `unsloth_zoo/__init__.py`, `device_type.py`, `hf_utils.py`, `loss_utils.py`, `patching_utils.py`, `peft_utils.py`, `tokenizer_utils.py`, `trainer_utils.py`, `stubs/` | LGPL-3.0-or-later | High (files) · Medium (commit ↔ wheel, §7) |

[Unsloth license at the inspected revision](https://github.com/unslothai/unsloth/blob/cc16f356560fcfd1806fe5da3118bec0f965f370/LICENSE)

## 2. Package metadata (PyPI JSON API, 2026-12-18)

Endpoint pattern: `https://pypi.org/pypi/<project>/<version>/json` (per-version `info` + `urls[]` with `digests.sha256`, `size`, `upload_time_iso_8601`) and `https://pypi.org/pypi/<project>/json` (latest `info`). No package file was downloaded.

| Project | Versions queried | Used for | Confidence |
|---|---|---|---|
| `unsloth` | 2026.12.10 (latest) | deps, license expression, wheel hash `da2f03a4…`, size 39,203,142 B, upload 2026-12-17T12:45:58Z | High |
| `unsloth-zoo` | 2026.12.8 (latest) | deps, license expression, wheel hash `e01c00b2…`, size 4,398,384 B, upload 12:34:28Z | High |
| `torch` | 2.6.0, 2.7.1, 2.10.0, 2.14.1, 2.16.0 (latest) | requires-python, license fields, deps, hashes/sizes | High |
| `torchvision` | 0.21.0, 0.29.2 | `torch==2.6.0` vs `torch>=2.14.0` conflict, hash | High |
| `transformers` | 4.57.6, 5.27.1 | deps (incl. `kernels`), license, hashes | High |
| `peft` | 0.22.0, 0.18.1 | deps, license, hash | High |
| `accelerate` | 1.16.0, 1.3.0 | deps, license, hash | High |
| `datasets` | 4.3.0, 5.2.0 | deps, license, hash | High |
| `tokenizers` | 0.22.1, 0.23.3, 1.0.0 | deps, hashes | High |
| `safetensors` | 0.6.2, 0.8.0 | hashes | High |
| `huggingface-hub` | 0.36.2, 1.32.0, 2.8.0 | deps (`httpx2`, `hf-xet`), hashes | High |
| `trl` | 0.29.1, 1.20.0, 0.18.2 | deps, hashes | High |
| `triton-windows` | 3.2.0.post19, 3.2.0.post21, 3.9.0.post30 (+ version list 3.2.0.post11 … 3.9.0.post30) | cp312 wheel hashes, license classifier, no requires_dist | High |
| `triton` | 3.2.0, 3.6.0, 3.9.0 | requires_python, license classifier | High |
| `bitsandbytes` | 0.51.0 | deps, license, hash | High |
| `xformers` | 0.0.29.post3, 0.0.36 | deps (`torch==2.6.0`), classifier, hash | High |
| `torchao` | 0.18.0 | hash, empty metadata | High |
| `cut-cross-entropy` | 25.1.1 | deps (`triton` only on Linux), hash | High |
| `kernels` | 0.19.3 | deps (`huggingface-hub>=1.32.0`), hash | High |
| `diffusers` | 0.43.0 (latest), 0.35.2, 0.36.0, 0.37.1, 0.40.0 | hf-hub constraint conflict, license | High |
| transitives | `numpy 2.5.5`, `pyarrow 26.0.1`, `pandas 3.1.2`, `dill 0.4.1` and `0.4.0`, `multiprocess 0.70.19` and `0.70.16`, `fsspec 2026.9.0` and `2025.9.0`, `xxhash 4.1.0`, `tqdm 4.70.2`, `pyyaml 6.0.5`, `packaging 26.4`, `filelock 4.6.2`, `regex 2026.12.10`, `psutil 7.2.2`, `typing-extensions 4.16.0`, `requests 2.34.2`, `certifi 2026.11.20`, `protobuf 7.37.0`, `sentencepiece 0.2.3`, `einops 0.8.2`, `hf-xet 1.8.2`, `httpx2 2.18.1`, `httpcore2 2.18.1`, `h11 0.16.0`, `truststore 0.10.5`, `anyio 4.16.0`, `idna 3.22`, `typer 0.29.4` and `0.28.0`, `click 8.5.1`, `rich 15.0.0`, `shellingham 1.5.4`, `annotated-doc 0.0.7`, `pydantic 2.14.4`, `pydantic-core 2.50.5`, `annotated-types 0.8.0`, `typing-inspection 0.4.5`, `markdown-it-py 4.4.0`, `mdurl 0.1.2`, `pygments 2.21.0`, `colorama 0.4.6`, `setuptools 84.2.1`, `sympy 1.14.0` and `1.13.1`, `mpmath 1.3.0`, `networkx 3.7`, `jinja2 3.1.6`, `MarkupSafe 3.0.4`, `python-dateutil 4.0.0`, `six 1.17.0`, `tzdata 2026.6`, `urllib3 2.8.1`, `charset_normalizer 3.5.3`, `tyro 1.0.17`, `wheel 0.48.0`, `json5 0.17.3`, `nest-asyncio 1.6.0`, `structlog 26.1.0`, `msgspec 0.23.0`, `pillow 13.0.0`, `hf_transfer 0.1.9`, `httpx 0.29.0`, `httpcore 1.0.9`, `tomlkit 0.15.3`, `aiohttp 3.14.5`, `aiohappyeyeballs 2.7.1`, `aiosignal 1.4.0`, `attrs 26.1.0`, `frozenlist 1.8.0`, `multidict 7.3.0`, `propcache 0.5.4`, `yarl 1.25.1`, `docstring-parser 0.18.0`, `typeguard 4.7.0`, `importlib-metadata 10.2.0`, `zipp 4.1.2`, `lazy-importer 0.1.0` | license fields, deps, hashes (see [DEPENDENCY_MATRIX.md](DEPENDENCY_MATRIX.md)) | High |

**Rev 2 re-check [S]:** every wheel row in [DEPENDENCY_MATRIX.md](DEPENDENCY_MATRIX.md) was re-verified by **exact wheel filename** against the per-version PyPI JSON (`urls[].filename`, `size`, `digests.sha256`) and the PyTorch index: 88 hash rows checked, 86 correct, **2 corrected** — `anyio 4.16.0` → `c66ae634e0b8228396b801741beb3294326d4b6102f7bba4041c0dfb58c29026`, `certifi 2026.11.20` → `7422df25243767b9877031a2248cb14d09ddac9beee846f4cef3d5c9191d488f`. (The review text's expected certifi string was 63 hex characters; the primary PyPI metadata value is 64 characters, ending `…1d488f`.) All SHA-256 values are 64 lowercase hex characters.

---

## 3. PyTorch wheel index

| URL | Used for | Confidence |
|---|---|---|
| `https://download.pytorch.org/whl/cu130/torch/` | `torch-2.10.0+cu130-cp312-cp312-win_amd64.whl` sha256 `224649fa…` (1,867,405,006 B), `.whl.metadata` sha256 `b019104f…` · `torch-2.14.1+cu130-cp312-cp312-win_amd64.whl` sha256 `0a09031e…` (1,990,608,063 B), `.whl.metadata` sha256 `95874f2f…` | High |
| `https://download.pytorch.org/whl/cu126/torch/` | `torch-2.6.0+cu126-cp312-cp312-win_amd64.whl` sha256 `b10c39c8…` (2,496,082,434 B), `.whl.metadata` sha256 `5e17c16e…` | High |
| `https://download.pytorch.org/whl/cu118/torch/` | `torch-2.7.1+cu118-cp313-cp313-win_amd64.whl` sha256 `3122e59a…` (2,817,175,599 B), `.whl.metadata` sha256 `85bfd62c…` (existing env · not to reuse) | High |
| `https://download.pytorch.org/whl/cu124/torch/` | checked for the torch 2.6.0 cu124 wheel · not used in the candidate pins | High |
| PEP 658 metadata `https://download.pytorch.org/whl/<index>/<wheel>.metadata` | Each fetched file's SHA-256 equals the index `data-core-metadata` / `data-dist-info-metadata` value (torch 2.6.0+cu126, 2.10.0+cu130, 2.14.1+cu130) · quoted `Requires-Dist` lines in [DEPENDENCY_MATRIX.md](DEPENDENCY_MATRIX.md) §2.3/§3.4 | High |
| `https://github.com/pytorch/pytorch` tags `v2.6.0`, `v2.10.0`, `v2.14.1` — **Windows** build scripts `.ci/pytorch/windows/cuda126.bat`, `.ci/pytorch/windows/cuda130.bat`, `.ci/pytorch/windows/build_env_setup.py` | `sm_75` in `TORCH_CUDA_ARCH_LIST` (v2.6.0 `5.0;6.0;6.1;7.0;7.5;8.0;8.6;9.0` · v2.10.0 `7.5;8.0;8.6;9.0;10.0;12.0` · v2.14.1 `TORCH_CUDA_ARCH_LIST_TABLE["130"]`) | High |

The architecture evidence comes from the Windows build scripts only.

---

## 4. Triton / Turing evidence

| Source | URL | What it says | Confidence |
|---|---|---|---|
| Triton README at tags `v3.2.0` … `v3.9.0` | `https://github.com/triton-lang/triton/tree/v3.2.0` (and v3.3.0, v3.4.0, v3.5.0, v3.6.0, v3.9.0) | Supported hardware: CC **7.0+** in v3.2.0 · CC **8.0+** from v3.3.0 | High |
| Triton backend source at those tags | `python/triton/backends/nvidia/compiler.py`, `driver.py`, `third_party/nvidia/backend/compiler.py`, `driver.py` | `sm_75` handling / capability gates per release | High |
| Triton PR #5066 | `https://github.com/triton-lang/triton/pull/5066` | "Deprecate MMAv1 · fallback to FMA for computeCapability < 80", merged 2024-11-05 | High |
| Triton PR #9970 | `https://github.com/triton-lang/triton/pull/9970` | "Restore MMA support for Turing GPUs" — closed unmerged 2026-04-09 · maintainer: support is ">= 80", no CI machines with sm75 | High |
| `triton-lang/triton-windows` README | `https://github.com/triton-lang/triton-windows` (`readme` branch, fetched 2026-12-18) | Turing: "Yes in Triton 3.2" · "Support for Volta and Turing was dropped since Triton 3.3, see PR #5066" · PyTorch↔Triton table (2.6→3.2, 2.7→3.3, 2.10→3.6, 2.14→3.8, 2.15→3.9) · data types for Turing: fp16 Y, bf16 N, fp8 N, fp4 N, int8 Y, int4 Y | Medium–High (project doc) |
| Unsloth docs — Requirements | `https://docs.unsloth.ai/get-started/install-and-update/requirements` (as served 2026-12-18) | "Minimum CUDA Capability 7.0 (V100, T4, Titan V, RTX 20 & 50, A100, H100 …)" · needs xformers, torch, BitsAndBytes, triton support | Low–Medium (docs) |
| Unsloth docs — Windows installation | `https://docs.unsloth.ai/get-started/install-and-update/windows-installation` (as served 2026-12-18) | Printed banner example `Torch 2.10.0+cu130 … Triton 3.6.0` · VS Build Tools 2022 and CUDA Toolkit installed by the setup script | Low–Medium (docs) |

---

## 5. Model, tokenizer and template

| Source | URL / revision | Values | Confidence |
|---|---|---|---|
| Qwen2.5-0.5B-Instruct repository | `https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct` at revision `7ae557604adf67be50417f59c2c2f167def9a775` · tree via `https://huggingface.co/api/models/Qwen/Qwen2.5-0.5B-Instruct/tree/7ae557604adf67be50417f59c2c2f167def9a775` | files: `config.json`, `generation_config.json`, `tokenizer_config.json`, `tokenizer.json`, `vocab.json`, `merges.txt`, `model.safetensors` (988,097,824 B, LFS sha256 `fdf756fa…`), `README.md`, `LICENSE` | High |
| `config.json` | same revision · 659 B · sha256 `18e18afcaccafade98daf13a54092927904649e1dd4eba8299ab717d5d94ff45` | `model_type: qwen2`, `architectures: [Qwen2ForCausalLM]`, 24 layers, hidden 896, 14 heads / 2 KV heads, intermediate 4864, vocab 151,936, `tie_word_embeddings: true`, `torch_dtype: bfloat16` | High |
| `generation_config.json` | same revision · 242 B · sha256 `e558847a8b4402616f1273797b015104dc266fe4b520056fca88823ba8f8ebe6` | — | High |
| `tokenizer_config.json` | same revision · 7,305 B · sha256 `5b5d4f65d0acd3b2d56a35b56d374a36cbc1c8fa5cf3b3febbbfabf22f359583` | `eos_token: <\|im_end\|>`, `pad_token: <\|endoftext\|>`, `bos_token: null`, `model_max_length: 131072`, `chat_template` 2,507 B sha256 `cd8e9439f0570856fd70470bf8889ebd8b5d1107207f67a5efb46e342330527f` | High |
| `README.md` / `LICENSE` | same revision · README 4,917 B sha256 `b19c806a904db6dc878a0462e70b551f6b7ac78dfbb88c2eb966ca2b9109ae15` · LICENSE 11,343 B sha256 `832dd9e00a68dd83b3c3fb9f5588dad7dcf337a0db50f7d9483f310cd292e92e` | `license: apache-2.0` · Apache License 2.0 text | High |
| `tokenizer.json`, `vocab.json`, `merges.txt` | same revision · HF tree API gives size + git-blob `oid` (tokenizer.json 7,031,645 B `443909a6…` · vocab.json 2,776,833 B `4783fe10…` · merges.txt 1,671,839 B `20024bfe…`) | SHA-256 **not captured** (open item D12c) · git-blob `oid` is a Git object id, not SHA-256 of content | — |

Only metadata and small text files were inspected for this model. Git object IDs cannot substitute for content digests.

### 5.1 Python interpreter sources (rev 2)

| Source | URL | What it says | Confidence |
|---|---|---|---|
| Python 3.12.16 release page | `https://www.python.org/downloads/release/python-31216/` | Security release, **"No installers"** · "Python 3.12.10 was the last full bugfix release of Python 3.12 with binary installers" | High |
| Python 3.12.11–3.12.15 release pages | `https://www.python.org/downloads/release/python-31211/` … `python-31215/` | "No installers" (security-only releases) | High |
| Python 3.13.18 release page | `https://www.python.org/downloads/release/python-31318/` | "No installers" | High |
| Python 3.12.10 release page | `https://www.python.org/downloads/release/python-31210/` | `python-3.12.10-amd64.exe`, 26,964,224 B, Last-Modified 2025-04-08T13:57:32Z, MD5 `5eddb0b6f12c852725de071ae681dde4` · `.sigstore`, `.asc`, `.spdx.json` (34,195 B) published · `.sha256` and `.md5` URLs return 404 | High |
| `python-3.12.10-amd64.exe.spdx.json` | same release page | SBOM for the installer · not analysed beyond existence/size | High (existence) |

## 6. Advisories and lifecycle

| Source | URL / path | Used for | Confidence |
|---|---|---|---|
| OSV API | `https://api.osv.dev/v1/query` (POST `{"package":{"name":…,"ecosystem":"PyPI"},"version":…}`), queried 2026-12-18 for 25 package/version pairs (see [DEPENDENCY_MATRIX.md](DEPENDENCY_MATRIX.md) §2.4, §3.5) | record counts, IDs, fixed versions | High (as of query date) |
| endoflife.date | `https://endoflife.date/api/python.json` | Python 3.12.16 current, EOL 2028-10 · 3.13.18 · 3.14.11 · 3.15.3 — note these are patch numbers · python.org shows 3.12.16/3.13.18 have no binary installers (§5.1) | Medium (third-party tracker · installer availability from python.org, High) |

## Interpretation limits

The Unsloth tag and the 2026.12.10 package were published close together, yet the repository and wheel dependency declarations differ. The Zoo version and constraints match more closely. Neither mapping establishes a reproducible build. No wheel archive was inspected, so file inclusion and component licenses inside the artifacts remain unresolved.

Hugging Face library behavior relies in part on upstream documentation and source comments. The advisory queries covered a subset of versions. Refresh them against any future exact dependency set. Treat upstream performance and device support claims as hypotheses until independent tests cover the target platform.
