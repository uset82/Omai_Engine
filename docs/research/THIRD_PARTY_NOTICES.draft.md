# RSH-01 · Third-party notice preparation

**Draft · 2026-12-18 · revision 2**

This checklist supports a future build review. A distribution needs complete, revision-specific notices for the components it actually contains. The [source inventory](UPSTREAM_LICENSES.md) gives version and license evidence for all 162 candidates, including tools and test dependencies. No dependency selection or redistribution is approved by this document.

## License groups observed

A module may occur in multiple groups. Counts describe the research graph and include alternative licenses. Verify every choice at packaging time.

| Group | Module entries |
|---|---:|
| MIT | 81 |
| BSD 3-Clause | 50 |
| BSD 2-Clause | 8 |
| Apache License 2.0 | 20 |
| ISC | 2 |
| Unlicense (dual-license alternatives) | 8 |
| SIL Open Font License 1.1 | 1 |
| Creative Commons Attribution 4.0 | 3 |
| CC0 1.0 | 1 |
| Mozilla Public License 2.0 | 1 |
| FreeType License (dual alternative) | 1 |
| GPL 2.0 or later (dual alternative — do not select) | 1 |

## Items requiring a recorded decision

| Component | Evidence to resolve before inclusion |
|---|---|
| `github.com/chengxilo/virtualterm v1.0.4` | No permission file was found in the archive. Exclude it or establish permission. |
| `github.com/ajstarks/deck`, its generator and `github.com/ajstarks/svgo` | Review CC BY 4.0 attribution, links and modification record. |
| `github.com/go-zeromq/goczmq/v4 v4.2.2` | Identify any MPL-2.0 files and determine source availability obligations for the distributed version. |
| `github.com/golang/freetype` | Resolve the choice between FTL and GPL-2.0-or-later and retain the chosen text. |
| `eliasnaur.com/font` | Track licenses per embedded font, including OFL reserved names and Apache notices. |
| Dual-licensed packages, ISC and CC0 components | Document the chosen terms, asset scope and notice requirements. |
| CUDA runtime and cuBLAS | Exclude runtime binaries from this release. Recheck the [CUDA terms](https://docs.nvidia.com/cuda/eula/index.html), applicable attachments and third-party notices before any proposed redistribution. |

## Packaging procedure

1. Resolve the approved graph with the selected toolchain. Compare versions and content hashes against the research inventory and resolve the compute API mismatch.
2. Record compiled packages, build tags, architecture, native libraries and bundled assets separately for each artifact.
3. Confirm permission for each included item. Replace or exclude unresolved entries.
4. Collect complete license, copyright, attribution, disclaimer and `NOTICE` files from the locked sources. Include any required source or change information.
5. Verify the final bundle against the artifact, retain its SHA-256 digest and request independent review.

Optional external providers have a [separate inventory](unsloth/LICENSE_INVENTORY.md).
