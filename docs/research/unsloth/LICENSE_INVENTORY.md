# RSH-02 · Provider license inventory

**Engineering review · 2026-12-18 · revision 2**

This [provider study](RSH_02_COMPATIBILITY.md) records source and metadata observations for a future decision. It provides no legal clearance. No wheel archive was opened. A package's declared license may differ from the set of terms governing its contents. Recheck every file in the approved artifact, including bundled libraries, before any adoption or redistribution.

## 1. Source evidence

The [source index](SOURCES.md) records the exact upstream revisions. The inspected Unsloth tree contains Apache-2.0 and AGPL-3.0 material. Its top-level `LICENSE`, root `COPYING`, `unsloth/kernels/moe/LICENSE`, Studio license and package discovery rules require joint review. The PyPI metadata advertises Apache-2.0. File inclusion in the wheel remains an inference from the build configuration.

[Unsloth Zoo](https://github.com/unslothai/unsloth-zoo/tree/63b5210806012a3740130c08ce322c79860540cb) declares LGPL-3.0-or-later. The [cross-entropy library](https://github.com/apple/ml-cross-entropy) uses custom terms. Keep these questions separate from the native [Go dependency review](../UPSTREAM_LICENSES.md).

## 2. Runtime dependency inventory

The rows correspond to the [candidate matrix](DEPENDENCY_MATRIX.md). The indicators are review prompts. N covers notices and license retention, N+ includes investigation of modification notices, F indicates file-level or limited copyleft review, and S signals broader source obligations to examine. Empty fields and unresolved licenses require independent confirmation.

### 2.1 F1 · Transformers and PEFT

| Package | Version | License (source) | Class | Notes |
|---|---|---|---|---|
| torch | 2.10.0+cu130 (alt 2.14.1+cu130) | **BSD-3-Clause** (PyPI metadata for 2.10.0 · 2.14.1 metadata lists a compound expression `Apache-2.0 AND Apache-2.0 WITH LLVM-exception AND BSD-2-Clause AND BSD-3-Clause AND BSL-1.0 AND MIT` · 2.16 metadata adds `ISC`, `Zlib`) | N | PyTorch's own `LICENSE` is BSD-3 · the wheel bundles third-party components under their own notices · the wheel's license metadata is not a single license. [L-flag L8 — read the wheel's `LICENSE`/`NOTICE` before any redistribution] |
| transformers | 5.27.1 | Apache-2.0 (metadata "Apache 2.0 License", classifier) | N+ | |
| peft | 0.22.0 | Apache-2.0 (metadata "Apache", classifier) | N+ | |
| accelerate | 1.16.0 | Apache-2.0 (metadata "Apache", classifier) | N+ | |
| datasets | 5.2.0 | Apache-2.0 (metadata "Apache 2.0", classifier) | N+ | |
| tokenizers | 0.23.3 | Apache-2.0 (classifier · `license` field null) | N+ | |
| safetensors | 0.8.0 | Apache-2.0 (classifier · field null) | N+ | |
| huggingface_hub | 2.8.0 | Apache-2.0 | N+ | |
| kernels | 0.19.3 | Apache-2.0 | N+ | |
| numpy | 2.5.5 | `BSD-3-Clause AND 0BSD AND MIT AND Zlib AND CC0-1.0` (metadata expression) | N | compound |
| pyarrow | 26.0.1 | Apache-2.0 | N+ | |
| pandas | 3.1.2 | BSD-3-Clause | N | |
| dill | 0.4.1 | BSD-3-Clause | N | |
| multiprocess | 0.70.19 | BSD-3-Clause | N | |
| fsspec | 2026.9.0 | BSD-3-Clause | N | |
| xxhash | 4.1.0 | BSD-2-Clause | N | |
| tqdm | 4.70.2 | `MPL-2.0 AND MIT` | F | MPL-2.0 is file-level copyleft · unmodified use needs notice |
| pyyaml | 6.0.5 | MIT | N | |
| packaging | 26.4 | `Apache-2.0 OR BSD-2-Clause` | N | |
| filelock | 4.6.2 | MIT | N | |
| regex | 2026.12.10 | `Apache-2.0 AND CNRI-Python` | N | CNRI-Python license text must be retained |
| psutil | 7.2.2 | BSD-3-Clause | N | |
| typing_extensions | 4.16.0 | PSF-2.0 | N | |
| hf-xet | 1.8.2 | Apache-2.0 | N+ | |
| httpx2 | 2.18.1 | BSD-3-Clause | N | new package (2026-12) |
| httpcore2 | 2.18.1 | BSD-3-Clause | N | new package |
| h11 | 0.16.0 | MIT | N | |
| truststore | 0.10.5 | MIT | N | |
| anyio | 4.16.0 | MIT | N | |
| idna | 3.22 | BSD-3-Clause | N | |
| typer | 0.29.4 | MIT | N | |
| click | 8.5.1 | BSD-3-Clause | N | |
| rich | 15.0.0 | MIT | N | |
| shellingham | 1.5.4 | ISC | N | |
| annotated-doc | 0.0.7 | MIT | N | |
| pydantic | 2.14.4 | MIT | N | |
| pydantic_core | 2.50.5 | MIT | N | |
| annotated_types | 0.8.0 | MIT | N | |
| typing_inspection | 0.4.5 | MIT | N | |
| markdown-it-py | 4.4.0 | MIT (metadata empty · upstream MIT) | N | verify at lock time |
| mdurl | 0.1.2 | MIT (metadata empty · upstream MIT) | N | verify at lock time |
| pygments | 2.21.0 | BSD-2-Clause | N | |
| colorama | 0.4.6 | BSD-3-Clause (metadata empty · upstream BSD-3) | N | verify at lock time |
| setuptools | 84.2.1 | MIT | N | |
| sympy | 1.14.0 | BSD-3-Clause (metadata "BSD") | N | |
| mpmath | 1.3.0 | BSD-3-Clause | N | |
| networkx | 3.7 | BSD-3-Clause | N | |
| jinja2 | 3.1.6 | BSD-3-Clause (classifier · field null) | N | |
| MarkupSafe | 3.0.4 | BSD-3-Clause | N | |
| python-dateutil | 4.0.0 | BSD-3-Clause (metadata · upstream dual Apache-2.0/BSD-3) | N | |
| tzdata | 2026.6 | Apache-2.0 | N+ | |
| tomlkit | 0.15.3 | MIT (PyPI metadata · required by `kernels 0.19.3` `tomlkit>=0.13.3`) | N | added in rev 2 |
| CPython interpreter (distribution pending D12d · candidate python.org 3.12.10 Windows installer) | — | PSF-2.0 | N | The installer bundles OpenSSL (Apache-2.0), SQLite (public domain), etc. · its SBOM is published by python.org (`…amd64.exe.spdx.json`). The 3.12.16 source-only tarball is **not** a binary installer and is not assumed. |

### 2.2 Additional U1 components

| Package | Version | License (source) | Class | Notes |
|---|---|---|---|---|
| unsloth | 2026.12.10 | Apache-2.0 declared · **may include AGPL-3.0 components** `studio/`, `unsloth_cli/`, `unsloth/kernels/moe/` | **S (AGPL parts)** | §1 |
| unsloth_zoo | 2026.12.8 | **LGPL-3.0-or-later** | **F (weak copyleft)** | §1 |
| cut_cross_entropy | 25.1.1 | Apple custom (non-SPDX, no patent grant) | N | §1 |
| triton-windows | 3.2.0.post19 | MIT (classifier · metadata field null) | N | mandatory declared dep (Windows AMD64) |
| trl | 0.29.1 | Apache-2.0 (`license_expression`) | N+ | |
| torchao | 0.18.0 | BSD-3-Clause (metadata empty · upstream BSD-3) | N | mandatory via `unsloth_zoo` · verify at lock time |
| xformers | 0.0.29.post3 | BSD-3-Clause (classifier "BSD License") | N | **mandatory declared dep** (Windows AMD64) · wheel content not inspected |
| bitsandbytes | 0.51.0 | MIT (`license_expression`) | N | **mandatory declared dep** (not used on the FP16 path) |
| torchvision | 0.21.0 | BSD-3-Clause (metadata "BSD") | N | **mandatory declared dep** (unbounded in metadata · pinned) |
| sentencepiece | 0.2.3 | Apache-2.0 | N+ | |
| einops | 0.8.2 | MIT | N | |
| protobuf | 7.37.0 | BSD-3-Clause | N | |
| msgspec | 0.23.0 | BSD-3-Clause | N | |
| pillow | 13.0.0 | MIT-CMU | N | |
| requests | 2.34.2 | Apache-2.0 | N+ | |
| certifi | 2026.11.20 | MPL-2.0 | F | file-level copyleft · in U1 (via `requests`) |
| diffusers | 0.37.1 | Apache-2.0 | N+ | **mandatory declared dep** (unbounded in metadata · pinned 0.37.1 because 0.43.0/0.40.0 need hf-hub ≥1.23–1.32, conflicting with `transformers 4.57.6`) |
| hf_transfer | 0.1.9 | Apache-2.0 (upstream · metadata field null) | N | **mandatory declared dep** · verify at lock time |
| typer | 0.28.0 | MIT | N | U1 pin differs from F1's 0.29.4 |
| tyro | 1.0.17 | MIT | N | **mandatory declared dep** (`unsloth` requires tyro) |
| wheel | 0.48.0 | MIT | N | |
| json5 | 0.17.3 | Apache-2.0 | N+ | |
| nest-asyncio | 1.6.0 | BSD (classifier · upstream BSD-2-Clause) | N | |
| structlog | 26.1.0 | `MIT OR Apache-2.0` | N | |
| urllib3 | 2.8.1 | MIT | N | |
| charset_normalizer | 3.5.3 | MIT | N | |
| python-dateutil | 4.0.0 | BSD-3-Clause | N | |
| sympy | **1.13.1** | BSD-3-Clause (metadata "BSD") | N | U1/F0 pin forced by `torch 2.6.0+cu126` (`sympy==1.13.1`) · F1 uses 1.14.0 |
| dill | 0.4.0 | BSD-3-Clause | N | `datasets 4.3.0` (`<0.4.1`) |
| multiprocess | 0.70.16 | BSD-3-Clause | N | `datasets 4.3.0` (`<0.70.17`) |
| fsspec | 2025.9.0 | BSD-3-Clause | N | `datasets 4.3.0` (`<=2025.9.0`) |
| aiohttp | 3.14.5 | `Apache-2.0 AND MIT` (metadata expression) | N+ | `fsspec[http]` extra · compound |
| aiohappyeyeballs | 2.7.1 | PSF-2.0 | N | aiohttp transitive |
| aiosignal | 1.4.0 | Apache-2.0 | N+ | aiohttp transitive |
| attrs | 26.1.0 | MIT | N | aiohttp transitive |
| frozenlist | 1.8.0 | Apache-2.0 | N+ | aiohttp/aiosignal transitive |
| multidict | 7.3.0 | Apache-2.0 | N+ | aiohttp/yarl transitive |
| propcache | 0.5.4 | Apache-2.0 | N+ | aiohttp/yarl transitive |
| yarl | 1.25.1 | Apache-2.0 | N+ | aiohttp transitive |
| httpx | 0.29.0 | BSD-3-Clause | N | `datasets 4.3.0` (`<1.0.0`) and `diffusers 0.37.1` (`<1.0.0`) |
| httpcore | 1.0.9 | BSD-3-Clause | N | httpx transitive |
| docstring-parser | 0.18.0 | MIT | N | tyro transitive |
| typeguard | 4.7.0 | MIT | N | tyro transitive |
| importlib-metadata | 10.2.0 | Apache-2.0 | N+ | diffusers 0.37.1 transitive |
| zipp | 4.1.2 | MIT | N | importlib-metadata transitive |
| lazy-importer | 0.1.0 | Apache-2.0 | N+ | importlib-metadata 10.2.0 transitive (py<3.15) |

## 3. Model, tokenizer and template

| Item | Revision | License | Evidence | Obligation if redistributed |
|---|---|---|---|---|
| `Qwen/Qwen2.5-0.5B-Instruct` weights (`model.safetensors` 988,097,824 B, LFS sha256 `fdf756fa…`) | `7ae557604adf67be50417f59c2c2f167def9a775` | **Apache-2.0** (README `license: apache-2.0`, `LICENSE` file in repo) | [S] HF API/tree at pinned rev | Retain copyright and license text, include `NOTICE` if present, state changes if modified. Local use with no conveyance: no distribution obligation triggered. Model files stay **outside Git**. |
| Tokenizer files (`tokenizer.json` 7,031,645 B, `vocab.json` 2,776,833 B, `merges.txt` 1,671,839 B · `tokenizer_config.json` 7,305 B, sha256 `5b5d4f65d0acd3b2d56a35b56d374a36cbc1c8fa5cf3b3febbbfabf22f359583`, git-blob oid `07bfe064…`) | same | Same repository license (Apache-2.0) | [S] HF tree API at pinned rev · raw `tokenizer_config.json` fetched | Same. Git-blob `oid` values (`443909a6…` tokenizer.json, `4783fe10…` vocab.json, `20024bfe…` merges.txt) are Git object ids, **not** SHA-256 of content · SHA-256 of those three files is not yet captured (D12c, §7). |
| Chat template (`chat_template` inside `tokenizer_config.json`, 2,507 B, sha256 `cd8e9439f0570856fd70470bf8889ebd8b5d1107207f67a5efb46e342330527f`) | same | Part of the same Apache-2.0 repository | [S] | Same. Note the template is Qwen's ChatML-style template · it is not a separate third-party work. |

Treat separately any adapter proposed for export. Review model terms, training data permission and the actual exported contents. The [fixture design](PILOT_FIXTURE_SPEC.md) uses original synthetic text.

## 4. GPU components

Review the [CUDA license and supplement](https://docs.nvidia.com/cuda/eula/index.html) and identify every bundled runtime, kernel, compiler and supporting library. Exclude CUDA binaries from this source release. An installed driver does not establish distribution rights.

## 5. Scenarios to review

| Scenario | Required review |
|---|---|
| Local pilot | Permitted use, license acceptance, isolation and exact artifacts. |
| Environment bundled in an installer | Component notices, source and relinking obligations, GPU terms and bundled subcomponents. |
| Network-accessible service | Scope of any applicable AGPL network-use terms and changes to the relevant programs. |
| Adapter export | Base-model terms, dataset rights, attribution and accidental inclusion of base weights. |
| Base-model redistribution | Exact model, tokenizer and template terms, notices and provenance. |

## 6. Advisories

Use the dated [dependency snapshot](DEPENDENCY_MATRIX.md) only to identify questions. Repeat the review for the final artifact set before adoption.

## 7. Packaging evidence

Preserve exact license and notice texts, component versions, content digests, modifications and any required source materials. Keep interpretation and approval records separate from repository metadata.

## 8. Ambiguities requiring qualified legal review

| ID | Ambiguity | Why it matters |
|---|---|---|
| **L1** | Repo-root `COPYING` is AGPL-3.0 while top-level `LICENSE` says `unsloth/*` is Apache-2.0 with AGPL only in `unsloth_cli/*` and `studio/*`. Which governs the repository and the source distribution? | Determines whether the whole `unsloth` source distribution is AGPL or only the carved-out subtrees. |
| **L2** | `unsloth/kernels/moe/` is AGPL-3.0 and sits under `unsloth/*`, which the top-level `LICENSE` calls Apache-2.0. | The top-level statement is contradicted by the subtree's own LICENSE. |
| **L3** | The published `unsloth 2026.12.10` wheel declares `license_expression = "Apache-2.0"` while the build configuration appears to include `studio/`, `unsloth_cli/`, `unsloth/kernels/moe/` (AGPL-3.0). | Potential mismatch between declared license and contents · must be resolved by opening the wheel (not authorized here) and by counsel. |
| **L4** | Does `import unsloth` (which may load or leave importable AGPL-licensed modules from the same distribution) create a "work based on" the AGPL parts? | Affects what OmAI would owe if it ever conveys or network-exposes anything importing Unsloth. |
| **L5** | Process isolation / separate virtualenv is not a license boundary. | "Do not assume process isolation eliminates license obligations." Conveyance and network-use triggers are factual. |
| **L6** | LGPL-3.0-or-later `unsloth_zoo` is mandatory at import. For a bundled product: what is the concrete relinking/source-provision mechanism for a Python package? | Determines whether U1 can ever be bundled, and how. |
| **L7** | `cut_cross_entropy` Apple custom license: non-SPDX, no express patent grant, subcomponent acknowledgements. | Policy fit (SPDX-only allow-list?) and patent posture. |
| **L8** | PyTorch wheels bundle many third-party components · PyPI metadata is not a single license and changed shape between 2.10.0 (BSD-3-Clause) and 2.14.1 (compound expression). | Redistribution notice obligations for a bundled F1 environment. |
| **L9** | NVIDIA CUDA EULA on runtime DLLs inside the PyTorch wheel: redistribution is permitted only under NVIDIA's terms and not as standalone DLLs. | Whether an OmAI installer may ship torch's CUDA DLLs at all. |
| **L10** | `triton-windows` wheel content (bundled compiler/components) not inspected. | Redistribution notices if U1 is ever bundled. |
| **L11** | `hf_transfer`, `torchao`, `xformers`, `markdown-it-py`, `mdurl`, `colorama`, `nest-asyncio`, `python-dateutil` have empty or ambiguous PyPI license fields · upstream licenses were not read in this pass. The same applies to any package marked "verify at lock time" in §2.1/§2.2 (e.g. `triton-windows`, `torchao`), and to every package whose license is taken from a trove classifier or a project declaration rather than a `license_expression`. | Confirm at lock time from the installed wheel's LICENSE file. |

This inventory approves no provider, deployment mode or packaging arrangement.
