# RSH-02 · Candidate dependency matrix

**Windows x64 · CPython 3.12 ABI · research snapshot of 2026-12-18 · revision 2**

The [research report](RSH_02_COMPATIBILITY.md) compares these candidate profiles for a possible post-MVP pilot. No resolver, installation or binary inspection took place. Do not use the tables as a lockfile. Every proposed dependency, license, model file, interpreter, storage budget and runtime experiment requires separate review.

The original study matched exact wheel filenames to the [PyPI JSON API](https://pypi.org/) and [PyTorch wheel indexes](https://download.pytorch.org/whl/). Digests and sizes below are publisher metadata. See [source provenance](SOURCES.md). A future authorized provisioning step must verify the actual bytes, provenance and dependency closure. Here **[S]** marks source evidence, **[D]** documentation, **[C]** a deduction, **[A]** an assumption and **[P]** a proposal.

## 1. Profile summary

| Profile | Python | torch | Triton | Unsloth | Use |
|---|---|---|---|---|---|
| **F1** | pending D12d (3.12.x) | `2.10.0+cu130` (alt `2.14.1+cu130`) | none | none | **Recommended primary pilot** (PEFT fallback) |
| **U1** | pending D12d (3.12.x) | `2.6.0+cu126` | `triton-windows 3.2.0.post19` (alt `post21`) | `2026.12.10` + `unsloth-zoo 2026.12.8` | Optional second arm, Turing pin — only after D12b/D12e |
| **F0** | pending D12d (3.12.x) | `2.6.0+cu126` | none | none | Control arm with U1's library versions · carries old advisories |
| **U2/U3** | — | — | — | — | Incompatible accelerated path (U2) or insufficient evidence (U3) |

### 1.1 Interpreter decision

The study found a source-only [Python 3.12.16 release](https://www.python.org/downloads/release/python-31216/) and an older [3.12.10 Windows installer](https://www.python.org/downloads/release/python-31210/). The latter predates later security fixes. Its published MD5 is inadequate for approval. Require trusted provenance, signature verification and SHA-256 of the selected distribution before use. Preserve existing environments. The choice remains open.

## 2. F1 · Transformers and PEFT

### 2.1 Direct pins (win_amd64, CPython 3.12)

| # | Package | Version | Wheel file | Size (B) | SHA-256 | Source |
|---|---|---|---|---|---|---|
| 1 | `torch` | **2.10.0+cu130** | `torch-2.10.0+cu130-cp312-cp312-win_amd64.whl` | 1,867,405,006 | `224649fa0ab181ec483cc368e3303dda1760e4ba31bea806b88979f855436aaa` | download.pytorch.org/whl/cu130 |
| 1-alt | `torch` | 2.14.1+cu130 | `torch-2.14.1+cu130-cp312-cp312-win_amd64.whl` | 1,990,608,063 | `0a09031e93632d14ef49553acd6211ece3ae9cdc0969a369b8c24e3cc4d15be9` | download.pytorch.org/whl/cu130 |
| 2 | `transformers` | **5.27.1** | `transformers-5.27.1-py3-none-any.whl` | 14,024,846 | `fa82934c056b7cbec8f5db14b2a9ed6ea80ca9e61594f35e434ce208ed5f3ca8` | PyPI |
| 3 | `peft` | **0.22.0** | `peft-0.22.0-py3-none-any.whl` | 886,740 | `397f09710e3e1b6ad730211468839aa271732b51a50e99d4f44f2a6e8d9a9f0b` | PyPI |
| 4 | `accelerate` | **1.16.0** | `accelerate-1.16.0-py3-none-any.whl` | 389,390 | `180885b6d7b05a19dc2dd6f722c5ce930f615e81e9e5f79d3ca910ddb9e6859e` | PyPI |
| 5 | `datasets` | **5.2.0** | `datasets-5.2.0-py3-none-any.whl` | 608,276 | `4be9e2882caaf5db13eadc39e93f3da2a995187b99acebac1595bf6c58dfa927` | PyPI |
| 6 | `tokenizers` | **0.23.3** | `tokenizers-0.23.3-cp310-abi3-win_amd64.whl` | 2,872,101 | `1f0823bb00c5fdc98e487354d54dd55a03848d61a1a0bf29a68c77f24f3b26c3` | PyPI |
| 7 | `safetensors` | **0.8.0** | `safetensors-0.8.0-cp310-abi3-win_amd64.whl` | 355,540 | `096ec1a98435df7beb08853bb5aa9081a84f23d0adc67ed1a0a10550f608373f` | PyPI |
| 8 | `huggingface_hub` | **2.8.0** | `huggingface_hub-2.8.0-py3-none-any.whl` | 874,943 | `e70940e7dda7b2c49d5bfe521d380501322ba9b96c33745318ffd902793c5ad6` | PyPI |
| 9 | `kernels` | **0.19.3** | `kernels-0.19.3-cp310-abi3-win_amd64.whl` | 2,605,523 | `40d7cbfbd4f5a7de3c1f8dabcdabc78696cd5a11852ab8d71453a18524f41b2f` | PyPI |

The torch alternatives are mutually exclusive. Resolve the advisory and platform questions for the chosen version. Inspect the provenance of newer packages including `httpx2` and `httpcore2`. The F1 proposal omits Triton, TRL and Unsloth.

### 2.2 Candidate transitive requirements

| Package | Version | Exact wheel file (win_amd64 / any) | Size (B) | SHA-256 | Pulled by |
|---|---|---|---|---|---|
| `numpy` | 2.5.5 | `numpy-2.5.5-cp312-cp312-win_amd64.whl` | 12,580,189 | `919eb420662b0b4ba34889df503f3d5329775b0c1d5f7e5f5af4fba8315b1e30` | torch, transformers, peft, accelerate, datasets, pandas |
| `pyarrow` | 26.0.1 | `pyarrow-26.0.1-cp312-cp312-win_amd64.whl` | 29,078,866 | `9379f0d1056cad6866c4697aec83a15830202ec7e0bd52f8bd508b316260fa61` | datasets (`>=24.0.0`) |
| `pandas` | 3.1.2 | `pandas-3.1.2-cp312-cp312-win_amd64.whl` | 10,679,544 | `32a1b598e148b8c1ea028f3dc1324dd0d8f4d2850e968151638edf6efd31c276` | datasets |
| `dill` | 0.4.1 | `dill-0.4.1-py3-none-any.whl` | 120,019 | `1e1ce33e978ae97fcfcff5638477032b801c46c7c65cf717f95fbc2248f79a9d` | datasets (`<0.4.2`), multiprocess |
| `multiprocess` | 0.70.19 | `multiprocess-0.70.19-py312-none-any.whl` | 150,281 | `3a56c0e85dd5025161bac5ce138dcac1e49174c7d8e74596537e729fd5c53c28` | datasets (`<0.70.20`) |
| `fsspec` | 2026.9.0 | `fsspec-2026.9.0-py3-none-any.whl` | 221,738 | `8dd6e646e99ea382bd85f97a45e6b526a442d79423a7dc673f1e2756d05fcb5f` | torch, datasets, hf-hub |
| `xxhash` | 4.1.0 | `xxhash-4.1.0-cp312-cp312-win_amd64.whl` | 48,252 | `0e687251ab499b3e6efaa0ed18e65a577d805ee59d7ac5347716489f6972b7ac` | datasets |
| `tqdm` | 4.70.2 | `tqdm-4.70.2-py3-none-any.whl` | 80,326 | `5420da0446299e28e4ffacbf567e78f76c304202c830ce2d8333284137ec592e` | many |
| `pyyaml` | 6.0.5 | `pyyaml-6.0.5-cp312-cp312-win_amd64.whl` | 154,977 | `f570b8a68c24563f835c398a63114daabc93edac6d96500018bf944ebe6b3e17` | many |
| `packaging` | 26.4 | `packaging-26.4-py3-none-any.whl` | 140,049 | `81383611a09c1bc0b08b76e0fd5829d7c6824c65b27a6aee339da133f4233ea2` | many |
| `filelock` | 4.6.2 | `filelock-4.6.2-py3-none-any.whl` | 250,162 | `115d34506566898db8d5ff1e2a09a7a5714442ba3e85c9865bd8fa77d7ce3a05` | torch, hf-hub, datasets |
| `regex` | 2026.12.10 | `regex-2026.12.10-cp312-cp312-win_amd64.whl` | 285,286 | `9c62b0cedc9fbb00e25db50576b3ed85e867eaad02c2f1ffad87e1f889b9aa85` | transformers (`>=2025.10.22`) |
| `psutil` | 7.2.2 | `psutil-7.2.2-cp37-abi3-win_amd64.whl` | 137,737 | `eb7e81434c8d223ec4a219b5fc1c47d0417b12be7ea866e24fb5ad6e84b3d988` | peft, accelerate |
| `typing_extensions` | 4.16.0 | `typing_extensions-4.16.0-py3-none-any.whl` | 45,571 | `481caa481374e813c1b176ada14e97f1f67a4539ce9cfeb3f350d78d6370c2e8` | torch, hf-hub, pydantic, anyio |
| `hf-xet` | 1.8.2 | `hf_xet-1.8.2-cp38-abi3-win_amd64.whl` | 4,147,924 | `314b8ad7f03acfa754cbe42f4e3776da9b5f5e53ee833a5de529ed098cceaaa2` | hf-hub (`>=1.8.0,<2`) |
| `httpx2` | 2.18.1 | `httpx2-2.18.1-py3-none-any.whl` | 99,428 | `72412b3d2491b60287ed0d261b197e3b1b884212a2054925cc486a8f3d878372` | hf-hub 2.8.0 (`>=2.0.0,<3`) |
| `httpcore2` | 2.18.1 | `httpcore2-2.18.1-py3-none-any.whl` | 87,299 | `7efa2a2bb6ee1c499859276252e65083b7ac434f9781a96c9a6d7178b9eec252` | httpx2 (`==2.18.1`) |
| `h11` | 0.16.0 | `h11-0.16.0-py3-none-any.whl` | 37,515 | `63cf8bbe7522de3bf65932fda1d9c2772064ffb3dae62d55932da54b31cb6c86` | httpcore2 (`>=0.16`) |
| `truststore` | 0.10.5 | `truststore-0.10.5-py3-none-any.whl` | 19,017 | `9aaaedaefaf06d8b206278cf8b5012bc897f485a874503501e12d776df78951c` | httpx2, httpcore2 |
| `anyio` | 4.16.0 | `anyio-4.16.0-py3-none-any.whl` | 134,521 | `c66ae634e0b8228396b801741beb3294326d4b6102f7bba4041c0dfb58c29026` | httpx2 (`>=4.10`) |
| `idna` | 3.22 | `idna-3.22-py3-none-any.whl` | 70,668 | `31a31af1332d71003834bba75d6ace36b5c68932a27e803d745d3fb0e78988e4` | httpx2 (`>=3.18`), anyio |
| `typer` | 0.29.4 | `typer-0.29.4-py3-none-any.whl` | 123,960 | `263ada9e3ccb6a12d5d40daaf0d1e7410d8fc34d1db6866fe75b3aecccb5e2de` | transformers 5.27.1 (`typer`) |
| `click` | 8.5.1 | `click-8.5.1-py3-none-any.whl` | 126,163 | `8bb5376d2006950386f8c6427613334a2acadc5f559cb80e638d00b4df957e37` | hf-hub (`>=8.4.2,<9`) |
| `rich` | 15.0.0 | `rich-15.0.0-py3-none-any.whl` | 310,654 | `33bd4ef74232fb73fe9279a257718407f169c09b78a87ad3d296f548e27de0bb` | typer (`>=13.8.0`) |
| `shellingham` | 1.5.4 | `shellingham-1.5.4-py2.py3-none-any.whl` | 9,755 | `7ecfff8f2fd72616f7481040475a65b2bf8af90a56c89140852d1120324e8686` | typer |
| `annotated-doc` | 0.0.7 | `annotated_doc-0.0.7-py3-none-any.whl` | 5,286 | `6bc31bbbec6dfaaedc1676dbc11dbda96fe22a2b5c400e9ebad113fec44a9dc6` | typer |
| `pydantic` | 2.14.4 | `pydantic-2.14.4-py3-none-any.whl` | 494,865 | `653a2ad9f6d8858529c77c72717d0ea991d6c6837fe683246b2f4b2bbfc3fadc` | typer (`>=2.5.3`) |
| `pydantic_core` | 2.50.5 | `pydantic_core-2.50.5-cp312-cp312-win_amd64.whl` | 2,269,672 | `baa107902f8e38011a5f79836d905eb6bfaac1d4b0bd09fc86509b711d0b09c8` | pydantic (`==2.50.5`) |
| `annotated_types` | 0.8.0 | `annotated_types-0.8.0-py3-none-any.whl` | 13,427 | `f072f4d804ea359e4eaf198b1af7a8b0943881a87f31bb764f8bf219bb9419e0` | pydantic (`>=0.6.0`) |
| `typing_inspection` | 0.4.5 | `typing_inspection-0.4.5-py3-none-any.whl` | 14,874 | `bc210535442b39e1bf2805e0c7a17dfd6a4ace760c84c7f7d16245d23a6b1c39` | pydantic (`>=0.4.4`) |
| `markdown-it-py` | 4.4.0 | `markdown_it_py-4.4.0-py3-none-any.whl` | 100,181 | `54aabf22be5c222fb6267aa11bed4c616658c7cee1ba0dc9bd87a1e3258395ad` | rich (`>=2.2.0`) |
| `mdurl` | 0.1.2 | `mdurl-0.1.2-py3-none-any.whl` | 9,979 | `84008a41e51615a49fc9966191ff91509e3c40b939176e643fd50a5c2196b8f8` | markdown-it-py (`~=0.1`) |
| `pygments` | 2.21.0 | `pygments-2.21.0-py3-none-any.whl` | 1,250,147 | `2363c69b61c4a97c838da3b130dcd6468f4848992b21a82f2a63ec34377137d9` | rich (`>=2.13.0,<3.0.0`) |
| `colorama` | 0.4.6 | `colorama-0.4.6-py2.py3-none-any.whl` | 25,335 | `4f1d9991f5acc0ca119f9d443620b77f9d6b33703e51011c16baf57afb285fc6` | typer, tqdm (Windows) |
| `setuptools` | 84.2.1 | `setuptools-84.2.1-py3-none-any.whl` | 876,263 | `ca140b45d5325a9478f880e351484f62fef15f336462e449ca0c03c873d589c2` | torch (py ≥ 3.12) |
| `sympy` | 1.14.0 | `sympy-1.14.0-py3-none-any.whl` | 6,299,353 | `e091cc3e99d2141a0ba2847328f5479b05d94a6635cb96148ccb3f34671bd8f5` | torch 2.10.0 (`>=1.13.3`) |
| `mpmath` | 1.3.0 | `mpmath-1.3.0-py3-none-any.whl` | 536,198 | `a0b2b9fe80bbcd81a6647ff13108738cfb482d481d826cc0e02f5b35e5c88d2c` | sympy (`<1.4,>=1.1.0`) — **not** 1.4.1 |
| `networkx` | 3.7 | `networkx-3.7-py3-none-any.whl` | 2,142,205 | `e3fd2c13a7814cee3746340d8d7f8598a67f16a58bf47fb7f8793fab6efca1b0` | torch (`>=2.5.1`) |
| `jinja2` | 3.1.6 | `jinja2-3.1.6-py3-none-any.whl` | 134,899 | `85ece4451f492d0c13c5dd7c13a64681a86afae63a5f347908daf103ce6d2f67` | torch |
| `MarkupSafe` | 3.0.4 | `markupsafe-3.0.4-cp312-cp312-win_amd64.whl` | 14,303 | `11935df9bf455ed0c04eb87bcd720f02b1fe5e02128a9430f23aed6f93336fc7` | jinja2 (`>=2.0`) |
| `python-dateutil` | 4.0.0 | `python_dateutil-4.0.0-py3-none-any.whl` | 92,853 | `a5e246f79eb80475e691bf93862cead98decd8a498cf53ba0516fcdc0f50dc1c` | pandas (`>=2.9.0`) |
| `tzdata` | 2026.6 | `tzdata-2026.6-py2.py3-none-any.whl` | 348,210 | `0a10eec6e13ef16b627fabed9a5f2ba61a62b1c67f327305f4e7e412a70b4aec` | pandas, dateutil (Windows) |
| `tomlkit` | 0.15.3 | `tomlkit-0.15.3-py3-none-any.whl` | 55,467 | `a83ce6de3b648e68dd9b50aabadad749ba823eb58b1d026f3c0a283c4767a9c1` | **kernels 0.19.3 (`tomlkit>=0.13.3`)** — added in rev 2 |

### 2.3 Selected constraint comparisons

| Consumer | Constraint (from its wheel metadata) | F1 pick | OK |
|---|---|---|---|
| torch 2.10.0+cu130 (cp312 win) | `filelock`, `typing-extensions>=4.10.0`, `setuptools` (py≥3.12), `sympy>=1.13.3`, `networkx>=2.5.1`, `jinja2`, `fsspec>=0.8.5` | satisfied (sympy 1.14.0 → mpmath<1.4 → 1.3.0) | yes |
| torch 2.14.1+cu130 (cp312 win, alt) | as above but `setuptools>=77.0.3` | 84.2.1 | yes |
| transformers 5.27.1 | `huggingface-hub>=2.4.0,<3.0` · `tokenizers>=0.23.1,<0.24.0` · `safetensors>=0.8.0` · `kernels>=0.19.1,<0.20` · `regex>=2025.10.22` · `tqdm>=4.60` · `numpy>=1.17` · `packaging>=20` · `pyyaml>=5.1` · `typer` | 2.8.0 / 0.23.3 / 0.8.0 / 0.19.3 / 2026.12.10 / 4.70.2 / 2.5.5 / 26.4 / 6.0.5 / 0.29.4 | yes |
| kernels 0.19.3 | `huggingface-hub>=1.32.0` · `packaging>=20.0` · `pyyaml>=6` · `tomlkit>=0.13.3` | 2.8.0 / 26.4 / 6.0.5 / **0.15.3** | yes |
| huggingface_hub 2.8.0 | `click>=8.4.2,<9` · `filelock>=3.10.0` · `fsspec>=2023.5.0` · `hf-xet>=1.8.0,<2.0.0` (x86_64) · `httpx2>=2.0.0,<3` · `packaging>=20.9` · `pyyaml>=5.1` · `tqdm>=4.42.1` · `typing-extensions>=4.1.0` | 8.5.1 / 4.6.2 / 2026.9.0 / 1.8.2 / 2.18.1 / 26.4 / 6.0.5 / 4.70.2 / 4.16.0 | yes |
| httpx2 2.18.1 | `anyio>=4.10` · `httpcore2==2.18.1` · `idna>=3.18` · `truststore>=0.10` · `typing-extensions>=4.5.0` (py<3.13) | 4.16.0 / 2.18.1 / 3.22 / 0.10.5 / 4.16.0 | yes |
| httpcore2 2.18.1 | `h11>=0.16` · `truststore>=0.10` | 0.16.0 / 0.10.5 | yes |
| anyio 4.16.0 | `idna>=2.8` · `typing_extensions>=4.16.0` (py<3.15) | 3.22 / 4.16.0 | yes |
| datasets 5.2.0 | `pyarrow>=24.0.0` · `dill>=0.3.0,<0.4.2` · `multiprocess<0.70.20` · `fsspec<=2026.9.0` · `huggingface-hub>=1.31.0,<3.0` · `tqdm>=4.66.3` · `xxhash` · `filelock` · `numpy>=1.17` · `pandas` · `packaging` · `pyyaml>=5.1` | 26.0.1 / 0.4.1 / 0.70.19 / 2026.9.0 / 2.8.0 / 4.70.2 / 4.1.0 / 4.6.2 / 2.5.5 / 3.1.2 / 26.4 / 6.0.5 | yes |
| accelerate 1.16.0 | `torch>=2.6.0` · `huggingface_hub>=0.21.0` · `safetensors>=0.4.3` · `numpy>=1.17` · `packaging>=20.0` · `psutil` · `pyyaml` | 2.10.0 / 2.8.0 / 0.8.0 / 2.5.5 / 26.4 / 7.2.2 / 6.0.5 | yes |
| peft 0.22.0 | `torch>=1.13.0` · `accelerate>=0.21.0` · `huggingface_hub>=0.25.0` · `safetensors` · `numpy` · `packaging` · `psutil` · `pyyaml` · `transformers` · `tqdm` | satisfied | yes |
| typer 0.29.4 | `pydantic>=2.5.3` · `rich>=13.8.0` · `shellingham>=1.3.0` · `annotated-doc>=0.0.2` · `colorama` (Windows) | 2.14.4 / 15.0.0 / 1.5.4 / 0.0.7 / 0.4.6 | yes |
| pydantic 2.14.4 | `annotated-types>=0.6.0` · `pydantic-core==2.50.5` · `typing-extensions>=4.16.0` · `typing-inspection>=0.4.4` | 0.8.0 / 2.50.5 / 4.16.0 / 0.4.5 | yes |
| rich 15.0.0 | `markdown-it-py>=2.2.0` · `pygments>=2.13.0,<3.0.0` | 4.4.0 / 2.21.0 | yes |
| pandas 3.1.2 | `numpy>=2.0.2` (py<3.14) · `python-dateutil>=2.9.0` · `tzdata` (win32) | 2.5.5 / 4.0.0 / 2026.6 | yes |
| sympy 1.14.0 | `mpmath<1.4,>=1.1.0` | 1.3.0 | yes |

### 2.4 Advisory snapshot

| Component | Version | OSV records | Highest-impact open items | Fixed in |
|---|---|---|---|---|
| torch | 2.10.0 | **2** | GHSA-rrmf-rvhw-rf47 (`torch.jit.script` memory corruption, local, low CVSS), PYSEC-2026-139 (CVE-2026-4538, local, no fixed version listed) | GHSA fixed 2.13.0 · PYSEC none |
| torch | 2.14.1 | **0** | — | — |
| torch | 2.6.0 | **25** | GHSA-63cw-57p8-fm3p (RCE via untrusted checkpoint, fixed 2.10.0) · GHSA-qfhq-4f3w-5fph, GHSA-vgrw-7cvw-pwgx, GHSA-rrmf-rvhw-rf47 (memory corruption, fixed 2.10.0/2.9.1/2.13.0) · 14 PYSEC records fixed in 2.7.x–2.9.x · 4 with no fixed version (GHSA-c678-jfcj-6jmf, GHSA-f4hp-rmr7-r7v8, GHSA-x3gm-94wq-g975, PYSEC-2026-139) | mixed |
| torch | 2.7.1 | **11** | same GHSA family as above | mixed |
| transformers | 5.27.1 | **0** | — | — |
| transformers | 4.57.6 | **11** | GHSA-29pf-2h5f-8g72 (RCE, fixed 5.3.0), GHSA-fgcw-684q-jj6r (fixed 5.5.0), GHSA-xrqw-3rrv-vx5w (`save_pretrained` path traversal, fixed 5.10.0), GHSA-x9r9-c232-4q39 (downloads custom generation code before trust consent, no fixed version listed), GHSA-69w3-r845-3855 (fixed 5.0.0rc3), PYSEC-2025-217 (no fixed version listed) | 5.x |
| datasets | 5.2.0 | **0** | — | — |
| datasets | 4.3.0 | **2** | GHSA-379c-qx7v-6h59 / PYSEC-2026-3716 (path traversal via `file_name` metadata) | 5.0.1 |
| peft 0.22.0, accelerate 1.16.0, tokenizers 0.22.1 / 1.0.0, hf-hub 0.36.2 / 2.8.0, safetensors 0.6.2 / 0.8.0, triton 3.2.0 / 3.6.0 / 3.9.0, trl 1.20.0, torchao 0.18.0, bitsandbytes 0.51.0, xformers 0.0.29.post3, cut-cross-entropy 25.1.1 | — | **0** each | — | — |

Unqueried or zero-count entries carry no safety assurance. This snapshot covers only the package and version combinations shown. Recheck new advisories before a decision.

### 2.5 Estimated footprint

| Item | Estimate |
|---|---|
| Download (wheels) | torch cu130 1.87 GB + all others (incl. numpy/pyarrow/pandas ≈ 0.055 GB, pydantic-core 0.002 GB, tomlkit 0.00006 GB) ≈ 0.10 GB → **≈ 2.0 GB** |
| Installed on disk (torch unpacked ~1.6–2.0×, others ~2×) | **≈ 3.5–4.5 GB** + interpreter (~0.15 GB for the python.org 3.12.10 install) |
| Model files (Qwen2.5-0.5B-Instruct @ `7ae55760…`) | `model.safetensors` 988,097,824 B · tokenizer/config ≈ 13 MB · **≈ 1.0 GB** |
| Adapter output | `adapter_model.safetensors` ≈ 1.1 MB + `adapter_config.json` |
| Caches (HF cache, `__pycache__`) | 0.1–0.5 GB |
| Total new storage estimate | 5–6 GB in addition to the required free-space reserve |

## 3. U1 · Optional Unsloth Turing candidate

### 3.1 Direct pins

| # | Package | Version | Wheel | Size (B) | SHA-256 | Source |
|---|---|---|---|---|---|---|
| 1 | `torch` | **2.6.0+cu126** | `torch-2.6.0+cu126-cp312-cp312-win_amd64.whl` | 2,496,082,434 | `b10c39c83e5d1afd639b5c9f5683b351e97e41390a93f59c59187004a9949924` | download.pytorch.org/whl/cu126 |
| 2 | `triton-windows` | **3.2.0.post19** | `triton_windows-3.2.0.post19-cp312-cp312-win_amd64.whl` | 40,040,942 | `b69a2194be737543fd8b0df46f3af8308b502863eb17f9a502b1fb46d2156885` | PyPI |
| 2-alt | `triton-windows` | 3.2.0.post21 | `triton_windows-3.2.0.post21-cp312-cp312-win_amd64.whl` | 39,710,794 | `f0294d4f85e98e735942d4db0771c4f05d7b13a481c99b520f1d9701f3e83966` | PyPI |
| 3 | `unsloth` | **2026.12.10** | `unsloth-2026.12.10-py3-none-any.whl` | 39,203,142 | `da2f03a4d599558210ecc37f6861f7e8035d0e7dcf1a8df36d132505f684dcd3` | PyPI |
| 4 | `unsloth_zoo` | **2026.12.8** | `unsloth_zoo-2026.12.8-py3-none-any.whl` | 4,398,384 | `e01c00b22e0d36afb45fba1dbe371c9e4aa0dce00b75ee4d405157713b7cd4fd` | PyPI |
| 5 | `transformers` | **4.57.6** | `transformers-4.57.6-py3-none-any.whl` | 11,993,498 | `4c9e9de11333ddfe5114bc872c9f370509198acf0b87a832a0ab9458e2bd0550` | PyPI |
| 6 | `peft` | 0.22.0 | `peft-0.22.0-py3-none-any.whl` | 886,740 | `397f09710e3e1b6ad730211468839aa271732b51a50e99d4f44f2a6e8d9a9f0b` | PyPI |
| 7 | `accelerate` | 1.16.0 | `accelerate-1.16.0-py3-none-any.whl` | 389,390 | `180885b6d7b05a19dc2dd6f722c5ce930f615e81e9e5f79d3ca910ddb9e6859e` | PyPI |
| 8 | `datasets` | **4.3.0** | `datasets-4.3.0-py3-none-any.whl` | 506,846 | `0ea157e72138b3ca6c7d2415f19a164ecf7d4c4fa72da2a570da286882e96903` | PyPI |
| 9 | `tokenizers` | **0.22.1** | `tokenizers-0.22.1-cp39-abi3-win_amd64.whl` | 2,674,684 | `65fd6e3fb11ca1e78a6a93602490f134d1fdeb13bcef99389d5102ea318ed138` | PyPI |
| 10 | `safetensors` | **0.6.2** | `safetensors-0.6.2-cp38-abi3-win_amd64.whl` | 320,192 | `c7b214870df923cbc1593c3faee16bec59ea462758699bd3fee399d00aac072c` | PyPI |
| 11 | `huggingface_hub` | **0.36.2** | `huggingface_hub-0.36.2-py3-none-any.whl` | 566,395 | `48f0c8eac16145dfce371e9d2d7772854a4f591bcb56c9cf548accf531d54270` | PyPI |
| 12 | `trl` | **0.29.1** | `trl-0.29.1-py3-none-any.whl` | 530,959 | `f9490cd1af93f3dce1cfdfe0fa1de108dbc46a2f6c2f90485cc2b4021c43eef3` | PyPI |
| 13 | `torchao` | **0.18.0** | `torchao-0.18.0-py3-none-any.whl` | 1,369,798 | `5c2b4485341bf28b7fed2c4fc95b9f298e209f41685350f067de85527a05585e` | PyPI |
| 14 | `cut_cross_entropy` | **25.1.1** | `cut_cross_entropy-25.1.1-py3-none-any.whl` | 22,672 | `e46f26d348f6a67927d17e65c5a212e795be13dcad5b10a77a200d6b8102d9d1` | PyPI |
| 15 | `einops` | 0.8.2 | `einops-0.8.2-py3-none-any.whl` | 65,638 | `54058201ac7087911181bfec4af6091bb59380360f069276601256a76af08193` | PyPI |
| 16 | `sentencepiece` | 0.2.3 | `sentencepiece-0.2.3-cp312-cp312-win_amd64.whl` | 1,655,435 | `972af959c63cde446210a8935524806820c253afa4b0a97d83c206b857085f44` | PyPI |
| 17 | `protobuf` | 7.37.0 | `protobuf-7.37.0-cp310-abi3-win_amd64.whl` | 473,735 | `ede61b5c93df06bbb412067ea5b07cd150e1eddafe368a4434186947a4ae4522` | PyPI |
| 18 | `torchvision` | **0.21.0** | `torchvision-0.21.0-cp312-cp312-win_amd64.whl` | 1,560,520 | `6eb75d41e3bbfc2f7642d0abba9383cc9ae6c5a4ca8d6b00628c225e1eaa63b3` | PyPI |
| 19 | `xformers` | 0.0.29.post3 | `xformers-0.0.29.post3-cp312-cp312-win_amd64.whl` | 167,743,565 | `3706eca371767ff9709595185910d809fc817ec3cf4234ef44d70d2b8844d7e2` | PyPI |
| 20 | `bitsandbytes` | 0.51.0 | `bitsandbytes-0.51.0-py3-none-win_amd64.whl` | 44,313,230 | `e4b144f135cdab7d3bb0ca9deca9522d1a5736f636091352d5f1e0f30202c037` | PyPI |
| 21 | `typer` | **0.28.0** | `typer-0.28.0-py3-none-any.whl` | 123,253 | `afd18929180b706c5e9a239f53c3c8136903553c0c2d460598bbaa924191d4ab` | PyPI |
| 22 | `diffusers` | **0.37.1** | `diffusers-0.37.1-py3-none-any.whl` | 5,001,536 | `0537c0b28cb53cf39d6195489bcf8f833986df556c10f5e28ab7427b86fc8b90` | PyPI |
| 23 | `hf_transfer` | 0.1.9 | `hf_transfer-0.1.9-cp38-abi3-win_amd64.whl` | 1,160,240 | `16f208fc678911c37e11aa7b586bc66a37d02e636208f18b6bc53d29b5df40ad` | PyPI |
| 24 | `tyro` | 1.0.17 | `tyro-1.0.17-py3-none-any.whl` | 217,323 | `89bbe5b4907965cac4077d2a1c3eaa3648afe177e214c57e490906d0ffef84c1` | PyPI |
| 25 | `wheel` | 0.48.0 | `wheel-0.48.0-py3-none-any.whl` | 33,320 | `3217dcc807155e45db462d7ef2431f5ddda0d7273b700d05a67b271ceb1287ab` | PyPI |
| 26 | `json5` | 0.17.3 | `json5-0.17.3-py3-none-any.whl` | 34,809 | `2c8b22a893c35cd6a3c5ccbf1dd1c7d02c25dc1b5897fea658f9bf08c2e05f9a` | PyPI |
| 27 | `nest-asyncio` | 1.6.0 | `nest_asyncio-1.6.0-py3-none-any.whl` | 5,195 | `87af6efd6b5e897c81050477ef65c62e2b2f35d51703cae01aff2905b1852e1c` | PyPI |
| 28 | `structlog` | 26.1.0 | `structlog-26.1.0-py3-none-any.whl` | 73,764 | `e081a26d6c373e6d201eca24eede26d8ffab07f88f477822e679183428d3d91e` | PyPI |
| 29 | `msgspec` | 0.23.0 | `msgspec-0.23.0-cp312-cp312-win_amd64.whl` | 207,534 | `4ea6a15d78dbb61b38ed786913ffde142b2c776c0d8ae517f2419aa3c9e299f9` | PyPI |
| 30 | `pillow` | 13.0.0 | `pillow-13.0.0-cp312-cp312-win_amd64.whl` | 7,272,166 | `ff3fe9eb621fbb9db4c4be33ab946f6bac5f98ab50ca8d3260503653656c961b` | PyPI |
| 31 | `requests` | 2.34.2 | `requests-2.34.2-py3-none-any.whl` | 73,075 | `2a0d60c172f83ac6ab31e4554906c0f3b3588d37b5cb939b1c061f4907e278e0` | PyPI |
| 32 | `certifi` | 2026.11.20 | `certifi-2026.11.20-py3-none-any.whl` | 127,913 | `7422df25243767b9877031a2248cb14d09ddac9beee846f4cef3d5c9191d488f` | PyPI |

The published Windows metadata lists `torchvision`, `xformers`, `bitsandbytes`, `diffusers` and `triton-windows` as required. Selecting ordinary LoRA leaves those requirements in place.

### 3.2 Shared with F1 (same versions, sizes, hashes — exact wheel filenames as in §2.2)

`numpy 2.5.5` · `pyarrow 26.0.1` · `pandas 3.1.2` · `xxhash 4.1.0` · `tqdm 4.70.2` · `pyyaml 6.0.5` · `packaging 26.4` · `filelock 4.6.2` · `regex 2026.12.10` · `psutil 7.2.2` · `typing_extensions 4.16.0` · `hf-xet 1.8.2` · `click 8.5.1` · `rich 15.0.0` · `shellingham 1.5.4` · `annotated-doc 0.0.7` · `colorama 0.4.6` · `setuptools 84.2.1` · `mpmath 1.3.0` · `networkx 3.7` · `jinja2 3.1.6` · `MarkupSafe 3.0.4` · `python-dateutil 4.0.0` · `tzdata 2026.6` · `idna 3.22` · `pydantic 2.14.4` · `pydantic_core 2.50.5` · `annotated_types 0.8.0` · `typing_inspection 0.4.5` · `markdown-it-py 4.4.0` · `mdurl 0.1.2` · `pygments 2.21.0`.

### 3.3 U1/F0-specific pins (not in F1)

| Package | Version | Exact wheel file | Size (B) | SHA-256 | Pulled by |
|---|---|---|---|---|---|
| `sympy` | **1.13.1** | `sympy-1.13.1-py3-none-any.whl` | 6,189,177 | `db36cdc64bf61b9b24578b6f7bab1ecdd2452cf008f34faa33776680c26d66f8` | **torch 2.6.0+cu126 cp312 win requires `sympy==1.13.1`** (not 1.14.0) |
| `dill` | **0.4.0** | `dill-0.4.0-py3-none-any.whl` | 119,668 | `44f54bf6412c2c8464c14e8243eb163690a9800dbe2c367330883b19c7561049` | datasets 4.3.0 (`<0.4.1`) |
| `multiprocess` | **0.70.16** | `multiprocess-0.70.16-py312-none-any.whl` | 146,741 | `fc0544c531920dde3b00c29863377f87e1632601092ea2daca74e4beb40faa2e` | datasets 4.3.0 (`<0.70.17`) |
| `fsspec` | **2025.9.0** | `fsspec-2025.9.0-py3-none-any.whl` | 199,289 | `530dc2a2af60a414a832059574df4a6e10cce927f6f4a78209390fe38955cfb7` | datasets 4.3.0 (`fsspec[http]<=2025.9.0`) |
| `aiohttp` | 3.14.5 | `aiohttp-3.14.5-cp312-cp312-win_amd64.whl` | 506,141 | `2cc38a4f2b516bef1714e690df87a0e043faf1a7693c82d860091684453d5111` | fsspec `[http]` extra |
| `aiohappyeyeballs` | 2.7.1 | `aiohappyeyeballs-2.7.1-py3-none-any.whl` | 15,038 | `9243213661e29250eb41368e5daa826fc017156c3b8a11440826b2e3ed376472` | aiohttp |
| `aiosignal` | 1.4.0 | `aiosignal-1.4.0-py3-none-any.whl` | 7,490 | `053243f8b92b990551949e63930a839ff0cf0b0ebbe0597b0f3fb19e1a0fe82e` | aiohttp |
| `attrs` | 26.1.0 | `attrs-26.1.0-py3-none-any.whl` | 67,548 | `c647aa4a12dfbad9333ca4e71fe62ddc36f4e63b2d260a37a8b83d2f043ac309` | aiohttp |
| `frozenlist` | 1.8.0 | `frozenlist-1.8.0-cp312-cp312-win_amd64.whl` | 44,591 | `34187385b08f866104f0c0617404c8eb08165ab1272e884abc89c112e9c00746` | aiohttp, aiosignal |
| `multidict` | 7.3.0 | `multidict-7.3.0-cp312-cp312-win_amd64.whl` | 98,523 | `cd2d5b45b50c198508925e8cde52a3ad8d88a236e868f36bb01774edebecd5b2` | aiohttp, yarl |
| `propcache` | 0.5.4 | `propcache-0.5.4-cp312-cp312-win_amd64.whl` | 46,190 | `98914de2c4d7f0f9f4a8c6ea4bf05841f4175796941e3ef7d47eb718f22311fb` | aiohttp, yarl |
| `yarl` | 1.25.1 | `yarl-1.25.1-cp312-cp312-win_amd64.whl` | 102,593 | `7d575b54cb3863ef9bc290ea4b009999d55dc237326131e4853cf33e888fee03` | aiohttp (`>=1.25.1`) |
| `httpx` | **0.29.0** | `httpx-0.29.0-py3-none-any.whl` | 73,532 | `6734dcf742ced6e8018e45d3f9f7728975b6b3e1085a24f3e2c056069d858bd1` | datasets 4.3.0 (`<1.0.0`), diffusers 0.37.1 (`<1.0.0`) |
| `httpcore` | 1.0.9 | `httpcore-1.0.9-py3-none-any.whl` | 78,784 | `2d400746a40668fc9dec9810239072b40b4484b640a8c38fd654a024c7a1bf55` | httpx (`==1.*`) |
| `h11` | 0.16.0 | `h11-0.16.0-py3-none-any.whl` | 37,515 | `63cf8bbe7522de3bf65932fda1d9c2772064ffb3dae62d55932da54b31cb6c86` | httpcore (`>=0.16`) |
| `anyio` | 4.16.0 | `anyio-4.16.0-py3-none-any.whl` | 134,521 | `c66ae634e0b8228396b801741beb3294326d4b6102f7bba4041c0dfb58c29026` | httpx (`anyio`) |
| `urllib3` | 2.8.1 | `urllib3-2.8.1-py3-none-any.whl` | 137,362 | `12e17a1ecf5a4b92c85b50e43c624b039033bf0ffadb98f77cd8e53fa57b0435` | requests (`<3,>=1.26`) |
| `charset_normalizer` | 3.5.3 | `charset_normalizer-3.5.3-cp312-cp312-win_amd64.whl` | 214,472 | `40b2ba91f0851aa864994b3c7022e4d96d09026717e6a72e44410d6fb3a74a13` | requests (`<4,>=2`) |
| `docstring-parser` | 0.18.0 | `docstring_parser-0.18.0-py3-none-any.whl` | 22,484 | `b3fcbed555c47d8479be0796ef7e19c2670d428d72e96da63f3a40122860374b` | tyro (`>=0.16`) |
| `typeguard` | 4.7.0 | `typeguard-4.7.0-py3-none-any.whl` | 38,022 | `18464521f97ed12123218be0feaa0ede5ec4e55c09ee30ebe3ada7b2266d5674` | tyro (`>=4.0.0`) |
| `importlib-metadata` | 10.2.0 | `importlib_metadata-10.2.0-py3-none-any.whl` | 34,109 | `c7a4bf1c7479601f6b8e437cfc14f4f77028ba62a8f34ae95cd93d9774dfba51` | diffusers 0.37.1 |
| `zipp` | 4.1.2 | `zipp-4.1.2-py3-none-any.whl` | 10,581 | `b30cb6cd253122169c47de245ca24a86bac2a5d3802ba15bf7ba6414eb9e144d` | importlib-metadata (`>=3.20`) |
| `lazy-importer` | 0.1.0 | `lazy_importer-0.1.0-py3-none-any.whl` | 12,580 | `bd93fab7bef18e842eea02b839410954d37889140dc64ca4d9680aec6880c739` | importlib-metadata 10.2.0 (`>=0.1`, py<3.15) |

### 3.4 Constraints and unresolved compatibility

The wheel metadata and source manifest differ. Review both at the selected release. The inspected Windows metadata for torch 2.6.0 fixes `sympy` at 1.13.1. Compatibility between `torchao 0.18.0` and torch 2.6.0, CUDA variants of the Windows xformers and bitsandbytes wheels, and the actual architecture targets inside binaries need confirmation. The matrix alone cannot establish that a consistent installation exists.

### 3.5 Advisories (same OSV snapshot)

| Component | Version | Records | Comment |
|---|---|---|---|
| torch | 2.6.0 | 25 | see §2.4 · includes RCE GHSA-63cw-57p8-fm3p fixed only in 2.10.0 |
| transformers | 4.57.6 | 11 | includes RCE GHSA-29pf-2h5f-8g72 (fixed 5.3.0) and path traversal GHSA-xrqw-3rrv-vx5w (fixed 5.10.0) |
| datasets | 4.3.0 | 2 | path traversal GHSA-379c-qx7v-6h59, fixed 5.0.1 |
| unsloth / unsloth-zoo / triton-windows 3.2.0.post19 / trl 0.29.1 / new transitives (httpx 0.29.0, aiohttp 3.14.5, pydantic 2.14.4, tyro 1.0.17, …) | — | not in OSV snapshot (queried triton 3.2.0/3.6.0/3.9.0 = 0 · trl 1.20.0 = 0) | re-query at provisioning |

### 3.6 Footprint estimate (U1) [C]

| Item | Estimate |
|---|---|
| Download (mandatory declared set) | torch cu126 2.496 GB + xformers 0.168 GB + bitsandbytes 0.044 GB + triton-windows 0.040 GB + diffusers 0.005 GB + unsloth 0.039 GB + zoo 0.0044 GB + torchvision 0.0016 GB + remaining pins/transitives ≈ 0.17 GB → **≈ 2.97 GB** |
| Installed | **≈ 5–7 GB** + interpreter (~0.15 GB) |
| Model + tokenizer | ≈ 1.0 GB |
| Triton JIT cache (first run) | ≈ 50–500 MB (not measured) |
| Total new storage estimate | 7–9 GB in addition to the required free-space reserve |

## 4. F0 · Optional control

For a matched comparison consider PEFT on the older U1 torch, Transformers, tokenizer and dataset versions without Unsloth or Triton. Resolve its own minimal package set separately. Older dependency and advisory risks still apply.

## 5. PyTorch wheel index details (official `download.pytorch.org`)

| Index | Wheel | Size (B) | Wheel SHA-256 | `.whl.metadata` SHA-256 (= index `data-core-metadata`) |
|---|---|---|---|---|
| `cu130` | `torch-2.10.0+cu130-cp312-cp312-win_amd64.whl` | 1,867,405,006 | `224649fa0ab181ec483cc368e3303dda1760e4ba31bea806b88979f855436aaa` | `b019104fa502911a0b6d9f884afae2717c52b32d2dbb0312d9e9aabb92d5bbc6` |
| `cu130` | `torch-2.14.1+cu130-cp312-cp312-win_amd64.whl` | 1,990,608,063 | `0a09031e93632d14ef49553acd6211ece3ae9cdc0969a369b8c24e3cc4d15be9` | `95874f2f1aeb88ba86465225f35a6ee58a6067c9887428f6f5883c534856b97d` |
| `cu126` | `torch-2.6.0+cu126-cp312-cp312-win_amd64.whl` | 2,496,082,434 | `b10c39c83e5d1afd639b5c9f5683b351e97e41390a93f59c59187004a9949924` | `5e17c16e174abef2ca006a91d085c7bdc686231c7b6bd0afd58de7dff8b2739f` |

### 5.1 Windows build configuration evidence

| Tag | File | Line / value |
|---|---|---|
| `v2.6.0` | `.ci/pytorch/windows/cuda126.bat` | line 40: `set TORCH_CUDA_ARCH_LIST=5.0;6.0;6.1;7.0;7.5;8.0;8.6;9.0` · line 43 (vision build) `-gencode=arch=compute_75,code=sm_75` |
| `v2.10.0` | `.ci/pytorch/windows/cuda130.bat` | line 40: `set TORCH_CUDA_ARCH_LIST=7.5;8.0;8.6;9.0;10.0;12.0` · line 43: `-gencode=arch=compute_75,code=sm_75` |
| `v2.14.1` | `.ci/pytorch/windows/build_env_setup.py` | `TORCH_CUDA_ARCH_LIST_TABLE["130"] = "7.5;8.0;8.6;9.0;10.0;12.0"` (lines 69–75 · comment: CUDA 13.x dropped sm_50/60/70, list kept in sync with `.ci/pytorch/windows/internal/cuda_config.bat`) |

These scripts list compute capability 7.5. Presence in a build configuration provides no runtime guarantee for distributed wheels, the selected driver or fused kernels.

## 6. Provisioning boundaries

If approved later, isolate each profile and its caches, verify a fully pinned wheel set offline with no source builds, and record interpreter, package and environment digests. Preserve the existing system environment. Restrict rollback to artifacts created by that provisioning operation. Keep the [license inventory](LICENSE_INVENTORY.md) and [offline qualification procedure](OFFLINE_BEHAVIOR.md) attached to any candidate.
