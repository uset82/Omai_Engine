# RSH-01 · GoMLX dependencies and license evidence

**Research snapshot · 2026-12-18 · revision 2**

The three candidate Go modules select incompatible versions of the compute API. Evaluate the CPU pair separately. Treat the combined graph as an inventory for review. This source comparison establishes neither a successful build nor permission to redistribute dependencies.

## What was inspected

The study traversed the three roots and their `require` edges using [Go module proxy](https://proxy.golang.org/) metadata, including requirements used by tools and tests. It kept the highest requested version per path and revisited upgrades. The resulting 162 entries describe a candidate graph. Go version selection, graph pruning, build tags and the actual compiled subset still need independent verification against a future lock.

For each version the study checked the source host at the recorded revision (142 modules) or inspected license entries in the exact proxy archive (19 modules). One module had no license file. The graph records the proxy origin or pseudo-version hash prefix where available. A plus sign in the license column lists observed texts. Confirm which apply to shipped files and which are alternatives.

## Candidate roots and version changes

| Module | Version | Commit | Go directive | License | go.mod facts |
|---|---|---|---|---|---|
| `github.com/gomlx/gomlx` | `v0.28.11` | `f843be677de21167325d18a0e6fe1d1e3e9220fc` | 1.27 | Apache-2.0 | 10 direct deps + 39 indirect, requires `github.com/gomlx/compute v0.1.9` and `tool github.com/dmarkham/enumer` |
| `github.com/gomlx/compute` | `v0.1.45` | `44662b8cc7064d84ffb5009e7b2aa339da59690f` | 1.26.0 | Apache-2.0 | 5 direct deps + 1 indirect (`go-logr/logr`) |
| `github.com/gomlx/compute-cuda` | `v0.1.10` | `7fd24e82aafabc70f119851192f94771c62893ff` | 1.27 | Apache-2.0 | 3 direct deps + 4 indirect, requires `github.com/gomlx/compute v0.1.45` |

| Module | gomlx requires | Selected | Reason |
|---|---|---|---|
| `github.com/gomlx/compute` | `v0.1.9` | `v0.1.45` | compute-cuda v0.1.10 requires v0.1.45 |
| `golang.org/x/exp` | `v0.0.0-20260410095643-746e56fc9e2f` | `v0.0.0-20260908205506-85c1c2202aba` | compute v0.1.45 / compute-cuda v0.1.10 |
| `golang.org/x/tools` | `v0.44.0` | `v0.50.0` | transitive requirement |
| `golang.org/x/mod` | `v0.35.0` | `v0.41.0` | transitive requirement |
| `golang.org/x/sync` | `v0.20.0` | `v0.23.0` | transitive requirement |
| `golang.org/x/sys` | `v0.43.0` | `v0.48.0` | transitive requirement |
| `golang.org/x/term` | `v0.40.0` | `v0.46.0` | transitive requirement |
| `golang.org/x/text` | `v0.35.0` | `v0.42.0` | transitive requirement |

Both GoMLX and the CUDA backend declare Go 1.27. The isolated CPU candidate uses `gomlx v0.28.11` with `compute v0.1.9` and excludes `compute-cuda`.

## Why the combined stack needs a decision

The [CUDA module manifest](https://proxy.golang.org/github.com/gomlx/compute-cuda/@v/v0.1.10.mod) raises `compute` to v0.1.45. GoMLX's generated layer normalization call passes five arguments. The newer signature takes a configuration object and four arguments in total. The random generator call supplies two arguments, while v0.1.45 also takes a generator algorithm. Selecting a backend by build tag leaves both call sites unchanged. Resolve the interface difference and verify the complete graph before considering the combined stack.

| Role | Pinned source line | Exact text |
|---|---|---|
| GoMLX generated `FusedLayerNorm` call | [gen_compute_ops.go:2942](https://github.com/gomlx/gomlx/blob/f843be677de21167325d18a0e6fe1d1e3e9220fc/core/graph/gen_compute_ops.go#L2942) | `result, err := g.currentFunc.backendFunc.FusedLayerNorm(x.outputOps[0], inputs.axes, inputs.epsilon, gammaVal, betaVal)` |
| `compute v0.1.9` declaration | [ops_fused.go:465](https://github.com/gomlx/compute/blob/e488f3060b3677d84a19acb5f57bbe093687734a/ops_fused.go#L465) | `FusedLayerNorm(x Value, axes []int, epsilon float64, gamma, beta Value) (Value, error)` |
| GoMLX generated `RNGBitGenerator` call | [gen_compute_ops.go:4851](https://github.com/gomlx/gomlx/blob/f843be677de21167325d18a0e6fe1d1e3e9220fc/core/graph/gen_compute_ops.go#L4851) | `v0, v1, err := g.currentFunc.backendFunc.RNGBitGenerator(state.outputOps[0], inputs.shape)` |
| `compute v0.1.9` declaration | [ops.go:726](https://github.com/gomlx/compute/blob/e488f3060b3677d84a19acb5f57bbe093687734a/ops.go#L726) | `RNGBitGenerator(state Value, shape shapes.Shape) (newState Value, values Value, err error)` |
| `compute v0.1.45` declaration | [ops_fused.go:812](https://github.com/gomlx/compute/blob/44662b8cc7064d84ffb5009e7b2aa339da59690f/ops_fused.go#L812) | `FusedLayerNorm(x, gamma, beta Value, config FusedLayerNormConfig) (Value, error)` |
| `compute v0.1.45` declaration | [ops.go:795](https://github.com/gomlx/compute/blob/44662b8cc7064d84ffb5009e7b2aa339da59690f/ops.go#L795) | `RNGBitGenerator(state Value, shape shapes.Shape, algorithm RNGAlgorithm) (newState Value, values Value, err error)` |

## Candidate inventory

| # | Module | Version | Commit | License | Evidence (exact version) |
|---|---|---|---|---|---|
| 1 | `codeberg.org/go-fonts/dejavu` | `v0.4.0` | `524cf2dde2b7` | BSD-3-Clause | [LICENSE](https://codeberg.org/go-fonts/dejavu/raw/commit/524cf2dde2b734ae27f7636c29099e1b6605239b/LICENSE) |
| 2 | `codeberg.org/go-fonts/latin-modern` | `v0.4.0` | `e51494c9578e` | BSD-3-Clause | [LICENSE](https://codeberg.org/go-fonts/latin-modern/raw/commit/e51494c9578ec3bded15071a058648a3d57328c2/LICENSE) |
| 3 | `codeberg.org/go-fonts/liberation` | `v0.5.0` | `705635f45f92` | BSD-3-Clause | [LICENSE](https://codeberg.org/go-fonts/liberation/raw/commit/705635f45f92025d7686cd4cead31107c0788adf/LICENSE) |
| 4 | `codeberg.org/go-fonts/stix` | `v0.3.0` | `447976329c2e` | BSD-3-Clause | [LICENSE](https://codeberg.org/go-fonts/stix/raw/commit/447976329c2e72bbe9154edec76a55c0a5e06b81/LICENSE) |
| 5 | `codeberg.org/go-latex/latex` | `v0.1.0` | `ebedd1ffed95` | BSD-3-Clause | [LICENSE](https://codeberg.org/go-latex/latex/raw/commit/ebedd1ffed95bf83f93072278508280f7e2c14a8/LICENSE) |
| 6 | `codeberg.org/go-pdf/fpdf` | `v0.10.0` | `9a0a112af2eb` | MIT | [LICENSE](https://codeberg.org/go-pdf/fpdf/raw/commit/9a0a112af2eb672248bd3b787152040aab6c5fef/LICENSE) |
| 7 | `dmitri.shuralyov.com/gpu/mtl` | `v0.0.0-20221208032759-85de2813cf6b` | `85de2813cf6b` | BSD-3-Clause | [License in module archive](https://proxy.golang.org/dmitri.shuralyov.com/gpu/mtl/@v/v0.0.0-20221208032759-85de2813cf6b.zip) |
| 8 | `eliasnaur.com/font` | `v0.0.0-20230308162249-dd43949cb42d` | `dd43949cb42d` | BSD-3-Clause + OFL-1.1 + MIT + Apache-2.0 | [License in module archive](https://proxy.golang.org/eliasnaur.com/font/@v/v0.0.0-20230308162249-dd43949cb42d.zip) |
| 9 | `gioui.org` | `v0.2.0` | `05f0dc251385` | Unlicense + MIT | [License in module archive](https://proxy.golang.org/gioui.org/@v/v0.2.0.zip) |
| 10 | `gioui.org/cpu` | `v0.0.0-20220412190645-f1e9e8c3b1f7` | `f1e9e8c3b1f7` | Unlicense + MIT | [License in module archive](https://proxy.golang.org/gioui.org/cpu/@v/v0.0.0-20220412190645-f1e9e8c3b1f7.zip) |
| 11 | `gioui.org/shader` | `v1.0.6` | `n/a` | Unlicense + MIT | [License in module archive](https://proxy.golang.org/gioui.org/shader/@v/v1.0.6.zip) |
| 12 | `gioui.org/x` | `v0.2.0` | `53a0f77a69a3` | Unlicense + MIT | [License in module archive](https://proxy.golang.org/gioui.org/x/@v/v0.2.0.zip) |
| 13 | `git.sr.ht/~jackmordaunt/go-toast` | `v1.0.0` | `5431b8313f42` | Unlicense + MIT | [License in module archive](https://proxy.golang.org/git.sr.ht/~jackmordaunt/go-toast/@v/v1.0.0.zip) |
| 14 | `git.sr.ht/~sbinet/cmpimg` | `v0.1.0` | `ec8fb7e69fe0` | BSD-3-Clause | [License in module archive](https://proxy.golang.org/git.sr.ht/~sbinet/cmpimg/@v/v0.1.0.zip) |
| 15 | `git.sr.ht/~sbinet/gg` | `v0.6.0` | `5cb2deb4819d` | MIT | [License in module archive](https://proxy.golang.org/git.sr.ht/~sbinet/gg/@v/v0.6.0.zip) |
| 16 | `git.wow.st/gmp/jni` | `v0.0.0-20210610011705-34026c7e22d0` | `34026c7e22d0` | BSD-3-Clause | [License in module archive](https://proxy.golang.org/git.wow.st/gmp/jni/@v/v0.0.0-20210610011705-34026c7e22d0.zip) |
| 17 | `github.com/ajstarks/deck` | `v0.0.0-20200831202436-30c9fc6549a9` | `30c9fc6549a9` | CC-BY-4.0 | [LICENSE](https://raw.githubusercontent.com/ajstarks/deck/30c9fc6549a9/LICENSE) |
| 18 | `github.com/ajstarks/deck/generate` | `v0.0.0-20210309230005-c3f852c02e19` | `c3f852c02e19` | CC-BY-4.0 | [LICENSE](https://raw.githubusercontent.com/ajstarks/deck/c3f852c02e19/LICENSE) |
| 19 | `github.com/ajstarks/svgo` | `v0.0.0-20211024235047-1546f124cd8b` | `1546f124cd8b` | CC-BY-4.0 | [LICENSE](https://raw.githubusercontent.com/ajstarks/svgo/1546f124cd8b/LICENSE) |
| 20 | `github.com/andybalholm/stroke` | `v0.0.0-20221221101821-bd29b49d73f0` | `bd29b49d73f0` | Unlicense + MIT | [LICENSE](https://raw.githubusercontent.com/andybalholm/stroke/bd29b49d73f0c389206919adc10ba4ffa45a5d22/LICENSE) |
| 21 | `github.com/aymanbagabas/go-osc52/v2` | `v2.0.1` | `ce73587a0f72` | MIT | [LICENSE](https://raw.githubusercontent.com/aymanbagabas/go-osc52/ce73587a0f72cf077e55f163e71ea1b5496a133c/LICENSE) |
| 22 | `github.com/aymanbagabas/go-udiff` | `v0.3.1` | `12b2bd1e7a5e` | MIT | [LICENSE-MIT](https://raw.githubusercontent.com/aymanbagabas/go-udiff/12b2bd1e7a5e19b34d634a99b8037508b869c7c9/LICENSE-MIT) |
| 23 | `github.com/bits-and-blooms/bitset` | `v1.24.4` | `8c1b8bcdf995` | BSD-3-Clause | [LICENSE](https://raw.githubusercontent.com/bits-and-blooms/bitset/8c1b8bcdf995b7f83578573264104dcab479440b/LICENSE) |
| 24 | `github.com/boombuler/barcode` | `v1.0.1` | `n/a` | MIT | [LICENSE](https://raw.githubusercontent.com/boombuler/barcode/v1.0.1/LICENSE) |
| 25 | `github.com/BurntSushi/toml` | `v0.3.1` | `n/a` | MIT | [COPYING](https://raw.githubusercontent.com/BurntSushi/toml/v0.3.1/COPYING) |
| 26 | `github.com/campoy/embedmd` | `v1.0.0` | `n/a` | Apache-2.0 | [LICENSE](https://raw.githubusercontent.com/campoy/embedmd/v1.0.0/LICENSE) |
| 27 | `github.com/charmbracelet/colorprofile` | `v0.4.3` | `d085584efb48` | MIT | [LICENSE](https://raw.githubusercontent.com/charmbracelet/colorprofile/d085584efb48f2ad470e96cd0f3dcb8cc68a034b/LICENSE) |
| 28 | `github.com/charmbracelet/lipgloss` | `v1.1.0` | `f0e45475a64e` | MIT | [LICENSE](https://raw.githubusercontent.com/charmbracelet/lipgloss/f0e45475a64ee60d712b81145172d3739db36a93/LICENSE) |
| 29 | `github.com/charmbracelet/x/ansi` | `v0.11.6` | `7642919e0bee` | MIT | [LICENSE](https://raw.githubusercontent.com/charmbracelet/x/7642919e0bee461e8b356f97f8e77e086fe44657/LICENSE) |
| 30 | `github.com/charmbracelet/x/cellbuf` | `v0.0.15` | `a1c614051099` | MIT | [LICENSE](https://raw.githubusercontent.com/charmbracelet/x/a1c614051099a0a065aaf1c8fa98f6110e492cbe/LICENSE) |
| 31 | `github.com/charmbracelet/x/exp/golden` | `v0.0.0-20241011142426-46044092ad91` | `46044092ad91` | MIT | [LICENSE](https://raw.githubusercontent.com/charmbracelet/x/46044092ad91b93dca957b7676c2b739e98720e9/LICENSE) |
| 32 | `github.com/charmbracelet/x/term` | `v0.2.2` | `4542a189d0fb` | MIT | [LICENSE](https://raw.githubusercontent.com/charmbracelet/x/4542a189d0fbeb156bb1df8730d253f2ef443c00/LICENSE) |
| 33 | `github.com/chengxilo/virtualterm` | `v1.0.4` | `54e2c97123c5` | NONE FOUND | NO LICENSE FILE IN MODULE ZIP (excluded) |
| 34 | `github.com/chromedp/cdproto` | `v0.0.0-20230802225258-3cf4e6d46a89` | `3cf4e6d46a89` | MIT | [LICENSE](https://raw.githubusercontent.com/chromedp/cdproto/3cf4e6d46a89f34a06867087d5ef602014b1bc13/LICENSE) |
| 35 | `github.com/chromedp/chromedp` | `v0.9.2` | `852a0b0eb0b6` | MIT | [LICENSE](https://raw.githubusercontent.com/chromedp/chromedp/852a0b0eb0b62d81ccbd86f81e978864f4b51e46/LICENSE) |
| 36 | `github.com/chromedp/sysutil` | `v1.0.0` | `n/a` | MIT | [LICENSE](https://raw.githubusercontent.com/chromedp/sysutil/v1.0.0/LICENSE) |
| 37 | `github.com/chzyer/logex` | `v1.2.1` | `n/a` | MIT | [LICENSE](https://raw.githubusercontent.com/chzyer/logex/v1.2.1/LICENSE) |
| 38 | `github.com/chzyer/readline` | `v1.5.1` | `n/a` | MIT | [LICENSE](https://raw.githubusercontent.com/chzyer/readline/v1.5.1/LICENSE) |
| 39 | `github.com/chzyer/test` | `v1.0.0` | `n/a` | MIT | [LICENSE](https://raw.githubusercontent.com/chzyer/test/v1.0.0/LICENSE) |
| 40 | `github.com/clipperhouse/displaywidth` | `v0.11.0` | `b6da6e784d77` | MIT | [LICENSE](https://raw.githubusercontent.com/clipperhouse/displaywidth/b6da6e784d7796398607efa9883b4d9f6e7be509/LICENSE) |
| 41 | `github.com/clipperhouse/stringish` | `v0.1.1` | `068e0243782a` | MIT | [LICENSE](https://raw.githubusercontent.com/clipperhouse/stringish/068e0243782a8680bc767d0ebff64b59f726dde5/LICENSE) |
| 42 | `github.com/clipperhouse/uax29/v2` | `v2.7.0` | `b03477d1fbba` | MIT | [LICENSE](https://raw.githubusercontent.com/clipperhouse/uax29/b03477d1fbba89df95a6b55da0a222b2e2228610/LICENSE) |
| 43 | `github.com/creack/pty` | `v1.1.9` | `n/a` | MIT | [LICENSE](https://raw.githubusercontent.com/creack/pty/v1.1.9/LICENSE) |
| 44 | `github.com/davecgh/go-spew` | `v1.1.2-0.20180830191138-d8f796af33cc` | `d8f796af33cc` | ISC | [LICENSE](https://raw.githubusercontent.com/davecgh/go-spew/d8f796af33cc/LICENSE) |
| 45 | `github.com/dmarkham/enumer` | `v1.6.1` | `d894a4589a47` | BSD-2-Clause | [LICENSE](https://raw.githubusercontent.com/dmarkham/enumer/d894a4589a47ad0c849f79b0117bc26593d8c4fb/LICENSE) |
| 46 | `github.com/ebitengine/purego` | `v0.11.3` | `3fc0c5fee75d` | Apache-2.0 | [LICENSE](https://raw.githubusercontent.com/ebitengine/purego/3fc0c5fee75d22b9514d778832e130f2697698a8/LICENSE) |
| 47 | `github.com/erkkah/margaid` | `v0.3.0` | `60717de3f436` | ISC | [LICENSE](https://raw.githubusercontent.com/erkkah/margaid/60717de3f43660b1197810a9c409522fca4e35c7/LICENSE) |
| 48 | `github.com/esiqveland/notify` | `v0.11.0` | `n/a` | BSD-3-Clause | [LICENSE.txt](https://raw.githubusercontent.com/esiqveland/notify/v0.11.0/LICENSE.txt) |
| 49 | `github.com/fatih/color` | `v1.18.0` | `1c8d8706604e` | MIT | [LICENSE.md](https://raw.githubusercontent.com/fatih/color/1c8d8706604ee5fb9a464e5097ba113101828a75/LICENSE.md) |
| 50 | `github.com/fsnotify/fsnotify` | `v1.8.0` | `a9bc2e01792f` | BSD-3-Clause | [LICENSE](https://raw.githubusercontent.com/fsnotify/fsnotify/a9bc2e01792f868516acf80817f7d7d7b3315409/LICENSE) |
| 51 | `github.com/go-gl/glfw/v3.3/glfw` | `v0.0.0-20231223183121-56fa3ac82ce7` | `56fa3ac82ce7` | BSD-3-Clause | [LICENSE](https://raw.githubusercontent.com/go-gl/glfw/56fa3ac82ce7e481a41043b1371dbdc2748e9f77/LICENSE) |
| 52 | `github.com/go-logr/logr` | `v1.4.3` | `38a1c47ef633` | Apache-2.0 | [LICENSE](https://raw.githubusercontent.com/go-logr/logr/38a1c47ef633fa6b2eee6b8f2e1371ba8626e557/LICENSE) |
| 53 | `github.com/go-ole/go-ole` | `v1.2.6` | `n/a` | MIT | [LICENSE](https://raw.githubusercontent.com/go-ole/go-ole/v1.2.6/LICENSE) |
| 54 | `github.com/go-rod/rod` | `v0.116.2` | `01a50b925312` | MIT | [LICENSE](https://raw.githubusercontent.com/go-rod/rod/01a50b925312b71fc59f6eb0d8f489a5195ec448/LICENSE) |
| 55 | `github.com/go-task/slim-sprig` | `v0.0.0-20230315185526-52ccab3ef572` | `52ccab3ef572` | MIT | [LICENSE.txt](https://raw.githubusercontent.com/go-task/slim-sprig/52ccab3ef572c7e1a2c258be183f9a9296d60152/LICENSE.txt) |
| 56 | `github.com/go-task/slim-sprig/v3` | `v3.0.0` | `b05cce61fffa` | MIT | [LICENSE.txt](https://raw.githubusercontent.com/go-task/slim-sprig/b05cce61fffa5c6dea6ac8b9a1f12b6e3fb7c894/LICENSE.txt) |
| 57 | `github.com/go-text/typesetting` | `v0.0.0-20230803102845-24e03d8b5372` | `24e03d8b5372` | Unlicense + BSD-3-Clause | [LICENSE](https://raw.githubusercontent.com/go-text/typesetting/24e03d8b53727f9bde175cd99eb00895d41659fa/LICENSE) |
| 58 | `github.com/go-text/typesetting-utils` | `v0.0.0-20230616150549-2a7df14b6a22` | `2a7df14b6a22` | Unlicense + BSD-3-Clause | [LICENSE](https://raw.githubusercontent.com/go-text/typesetting-utils/2a7df14b6a22002bb0f363eea56622c89e90fed8/LICENSE) |
| 59 | `github.com/go-zeromq/goczmq/v4` | `v4.2.2` | `n/a` | MPL-2.0 | [LICENSE](https://raw.githubusercontent.com/go-zeromq/goczmq/v4.2.2/LICENSE) |
| 60 | `github.com/go-zeromq/zmq4` | `v0.17.0` | `4c3d707b8b4b` | BSD-3-Clause | [LICENSE](https://raw.githubusercontent.com/go-zeromq/zmq4/4c3d707b8b4b6e426259ade47cf7ad6a3a365be0/LICENSE) |
| 61 | `github.com/gobwas/httphead` | `v0.1.0` | `n/a` | MIT | [LICENSE](https://raw.githubusercontent.com/gobwas/httphead/v0.1.0/LICENSE) |
| 62 | `github.com/gobwas/pool` | `v0.2.1` | `n/a` | MIT | [LICENSE](https://raw.githubusercontent.com/gobwas/pool/v0.2.1/LICENSE) |
| 63 | `github.com/gobwas/ws` | `v1.2.1` | `c000e814bf42` | MIT | [LICENSE](https://raw.githubusercontent.com/gobwas/ws/c000e814bf4238083803571c5126a8cffeaa438b/LICENSE) |
| 64 | `github.com/goccmack/gocc` | `v0.0.0-20230228185258-2292f9e40198` | `2292f9e40198` | Apache-2.0 | [LICENSE](https://raw.githubusercontent.com/goccmack/gocc/2292f9e40198d1d43db1e951089d4edd34079619/LICENSE) |
| 65 | `github.com/godbus/dbus/v5` | `v5.0.6` | `n/a` | BSD-2-Clause | [LICENSE](https://raw.githubusercontent.com/godbus/dbus/v5.0.6/LICENSE) |
| 66 | `github.com/gofrs/flock` | `v0.13.0` | `bfec60bb0261` | BSD-3-Clause | [LICENSE](https://raw.githubusercontent.com/gofrs/flock/bfec60bb026171031050af631b6dec974f14e9fa/LICENSE) |
| 67 | `github.com/gofrs/uuid` | `v4.4.0+incompatible` | `8345c9a6e830` | MIT | [LICENSE](https://raw.githubusercontent.com/gofrs/uuid/8345c9a6e83034ec02edb1887c08c6c7fbfdd9ee/LICENSE) |
| 68 | `github.com/golang/freetype` | `v0.0.0-20170609003504-e2365dfdc4a0` | `e2365dfdc4a0` | GPL-2.0+ + FTL | [LICENSE](https://raw.githubusercontent.com/golang/freetype/e2365dfdc4a0/LICENSE) |
| 69 | `github.com/golang/mock` | `v1.6.0` | `n/a` | Apache-2.0 | [LICENSE](https://raw.githubusercontent.com/golang/mock/v1.6.0/LICENSE) |
| 70 | `github.com/golang/protobuf` | `v1.5.0` | `n/a` | BSD-3-Clause | [LICENSE](https://raw.githubusercontent.com/golang/protobuf/v1.5.0/LICENSE) |
| 71 | `github.com/gomlx/bsplines` | `v0.2.0` | `fe0970e9a57b` | Apache-2.0 | [LICENSE](https://raw.githubusercontent.com/gomlx/bsplines/fe0970e9a57b54e84d586cefaf4eb2f39c972a68/LICENSE) |
| 72 | `github.com/gomlx/compute` | `v0.1.45` | `44662b8cc706` | Apache-2.0 | [LICENSE](https://raw.githubusercontent.com/gomlx/compute/44662b8cc7064d84ffb5009e7b2aa339da59690f/LICENSE) |
| 73 | `github.com/gomlx/compute-cuda` | `v0.1.10` | `7fd24e82aafa` | Apache-2.0 | [LICENSE](https://raw.githubusercontent.com/gomlx/compute-cuda/7fd24e82aafabc70f119851192f94771c62893ff/LICENSE) |
| 74 | `github.com/gomlx/compute-onnx` | `v0.1.8` | `e728c1b94c8a` | Apache-2.0 | [LICENSE](https://raw.githubusercontent.com/gomlx/compute-onnx/e728c1b94c8a3861b654506290783b7d38712808/LICENSE) |
| 75 | `github.com/gomlx/exceptions` | `v0.0.3` | `3f273ab738e3` | Apache-2.0 | [LICENSE](https://raw.githubusercontent.com/gomlx/exceptions/3f273ab738e394b47b5f0e7f234c621e519e3a46/LICENSE) |
| 76 | `github.com/gomlx/go-xla` | `v0.4.8` | `beade9d56be5` | Apache-2.0 | [LICENSE](https://raw.githubusercontent.com/gomlx/go-xla/beade9d56be536ca498f7291f30358aafb67a0b2/LICENSE) |
| 77 | `github.com/gomlx/gomlx` | `v0.28.11` | `f843be677de2` | Apache-2.0 | [LICENSE](https://raw.githubusercontent.com/gomlx/gomlx/f843be677de21167325d18a0e6fe1d1e3e9220fc/LICENSE) |
| 78 | `github.com/google/go-cmp` | `v0.7.0` | `9b12f366a942` | BSD-3-Clause | [LICENSE](https://raw.githubusercontent.com/google/go-cmp/9b12f366a942ebc7254abc7f32ca05068b455fb7/LICENSE) |
| 79 | `github.com/google/pprof` | `v0.0.0-20240424215950-a892ee059fd6` | `a892ee059fd6` | Apache-2.0 | [LICENSE](https://raw.githubusercontent.com/google/pprof/a892ee059fd6552a08e20f612c277dcc916cbe1e/LICENSE) |
| 80 | `github.com/google/uuid` | `v1.6.0` | `0f11ee6918f4` | BSD-3-Clause | [LICENSE](https://raw.githubusercontent.com/google/uuid/0f11ee6918f41a04c201eceeadf612a377bc7fbc/LICENSE) |
| 81 | `github.com/gowebapi/webapi` | `v0.0.0-20221221115732-41cedfc27a0b` | `41cedfc27a0b` | BSD-3-Clause | [LICENSE](https://raw.githubusercontent.com/gowebapi/webapi/41cedfc27a0bd35c1220dd0fe4b4c4505c33b0ea/LICENSE) |
| 82 | `github.com/gx-org/backend` | `v0.3.0` | `d172b5653b4c` | Apache-2.0 | [LICENSE](https://raw.githubusercontent.com/gx-org/backend/d172b5653b4c7b1e59cfa205fb5b2ef96ca47a42/LICENSE) |
| 83 | `github.com/gx-org/gx` | `v0.6.1` | `78d87631a353` | Apache-2.0 | [LICENSE](https://raw.githubusercontent.com/gx-org/gx/78d87631a353c8bfec0225df3a27df41177115cc/LICENSE) |
| 84 | `github.com/huandu/xstrings` | `v1.4.0` | `6ae33fe8028c` | MIT | [LICENSE](https://raw.githubusercontent.com/huandu/xstrings/6ae33fe8028ca830b1d07eebeee74e2399b5027e/LICENSE) |
| 85 | `github.com/ianlancetaylor/demangle` | `v0.0.0-20240312041847-bd984b5ce465` | `bd984b5ce465` | BSD-3-Clause | [LICENSE](https://raw.githubusercontent.com/ianlancetaylor/demangle/bd984b5ce465cae93d894caa85838021209b9a57/LICENSE) |
| 86 | `github.com/janpfeifer/go-benchmarks` | `v0.1.1` | `de2116e4bd3f` | MIT | [LICENSE](https://raw.githubusercontent.com/janpfeifer/go-benchmarks/de2116e4bd3f73896dd52347d8a60bb01bd59871/LICENSE) |
| 87 | `github.com/janpfeifer/gonb` | `v0.11.5` | `04d33f2f62b4` | MIT | [LICENSE](https://raw.githubusercontent.com/janpfeifer/gonb/04d33f2f62b4ed46da5279ea7259f4bebaef5fa3/LICENSE) |
| 88 | `github.com/janpfeifer/must` | `v0.2.0` | `387a844298ba` | Apache-2.0 | [LICENSE](https://raw.githubusercontent.com/janpfeifer/must/387a844298ba3ee521e9ce7439376d80811582e1/LICENSE) |
| 89 | `github.com/jezek/xgb` | `v1.1.1` | `173fab59d620` | BSD-3-Clause | [LICENSE](https://raw.githubusercontent.com/jezek/xgb/173fab59d6200a1502285d5d66cc21c732122a96/LICENSE) |
| 90 | `github.com/josharian/intern` | `v1.0.0` | `n/a` | MIT | [License in module archive](https://proxy.golang.org/github.com/josharian/intern/@v/v1.0.0.zip) |
| 91 | `github.com/k0kubun/go-ansi` | `v0.0.0-20180517002512-3bf9e2903213` | `3bf9e2903213` | MIT | [LICENSE.txt](https://raw.githubusercontent.com/k0kubun/go-ansi/3bf9e2903213/LICENSE.txt) |
| 92 | `github.com/kisielk/gotool` | `v1.0.0` | `n/a` | MIT | [LICENSE](https://raw.githubusercontent.com/kisielk/gotool/v1.0.0/LICENSE) |
| 93 | `github.com/kr/pretty` | `v0.3.1` | `3cd153a126da` | MIT | [License in module archive](https://proxy.golang.org/github.com/kr/pretty/@v/v0.3.1.zip) |
| 94 | `github.com/kr/text` | `v0.2.0` | `n/a` | MIT | [License in module archive](https://proxy.golang.org/github.com/kr/text/@v/v0.2.0.zip) |
| 95 | `github.com/ledongthuc/pdf` | `v0.0.0-20220302134840-0c2507a12d80` | `0c2507a12d80` | BSD-3-Clause | [LICENSE](https://raw.githubusercontent.com/ledongthuc/pdf/0c2507a12d80/LICENSE) |
| 96 | `github.com/lucasb-eyer/go-colorful` | `v1.3.0` | `680f8257cbbd` | MIT | [LICENSE](https://raw.githubusercontent.com/lucasb-eyer/go-colorful/680f8257cbbd7f283eaf717de5ce105a6a741bd6/LICENSE) |
| 97 | `github.com/mailru/easyjson` | `v0.7.7` | `n/a` | MIT | [LICENSE](https://raw.githubusercontent.com/mailru/easyjson/v0.7.7/LICENSE) |
| 98 | `github.com/mattn/go-colorable` | `v0.1.14` | `1f71342c1ee7` | MIT | [LICENSE](https://raw.githubusercontent.com/mattn/go-colorable/1f71342c1ee78c126bcb69cd26ed8c2be7e016b3/LICENSE) |
| 99 | `github.com/mattn/go-isatty` | `v0.0.20` | `a7c02353c47b` | MIT | [LICENSE](https://raw.githubusercontent.com/mattn/go-isatty/a7c02353c47bc4ec6b30dc9628154ae4fe760c11/LICENSE) |
| 100 | `github.com/mattn/go-runewidth` | `v0.0.21` | `b7b94fb7ad3f` | MIT | [LICENSE](https://raw.githubusercontent.com/mattn/go-runewidth/b7b94fb7ad3f110e74dc776907d1eb1663baef90/LICENSE) |
| 101 | `github.com/MetalBlueberry/go-plotly` | `v0.7.0` | `d3bd6f1de93a` | MIT | [LICENSE](https://raw.githubusercontent.com/MetalBlueberry/go-plotly/d3bd6f1de93ae31829b84194dc5a6f768c3f5cef/LICENSE) |
| 102 | `github.com/mitchellh/colorstring` | `v0.0.0-20190213212951-d06e56a500db` | `d06e56a500db` | MIT | [LICENSE](https://raw.githubusercontent.com/mitchellh/colorstring/d06e56a500db/LICENSE) |
| 103 | `github.com/muesli/termenv` | `v0.16.0` | `2e6fa35162bb` | MIT | [LICENSE](https://raw.githubusercontent.com/muesli/termenv/2e6fa35162bb1c735367736319813b2dc01a77a4/LICENSE) |
| 104 | `github.com/onsi/ginkgo/v2` | `v2.17.2` | `7836496233b9` | MIT | [LICENSE](https://raw.githubusercontent.com/onsi/ginkgo/7836496233b965f84a4e0268c0173ff1154a9447/LICENSE) |
| 105 | `github.com/onsi/gomega` | `v1.33.0` | `f2e65fc89a92` | MIT | [LICENSE](https://raw.githubusercontent.com/onsi/gomega/f2e65fc89a9236e471ae9832a3e91cc17642ec16/LICENSE) |
| 106 | `github.com/orisano/pixelmatch` | `v0.0.0-20220722002657-fb0b55479cde` | `fb0b55479cde` | MIT | [LICENSE](https://raw.githubusercontent.com/orisano/pixelmatch/fb0b55479cde/LICENSE) |
| 107 | `github.com/pascaldekloe/name` | `v1.0.0` | `n/a` | CC0-1.0 | [LICENSE](https://raw.githubusercontent.com/pascaldekloe/name/v1.0.0/LICENSE) |
| 108 | `github.com/phpdave11/gofpdf` | `v1.4.2` | `n/a` | MIT | [LICENSE](https://raw.githubusercontent.com/phpdave11/gofpdf/v1.4.2/LICENSE) |
| 109 | `github.com/phpdave11/gofpdi` | `v1.0.13` | `n/a` | MIT | [LICENSE](https://raw.githubusercontent.com/phpdave11/gofpdi/v1.0.13/LICENSE) |
| 110 | `github.com/pkg/browser` | `v0.0.0-20240102092130-5ac0b6a4141c` | `5ac0b6a4141c` | BSD-2-Clause | [LICENSE](https://raw.githubusercontent.com/pkg/browser/5ac0b6a4141c771a0d3a081c36b87c977cf9c7db/LICENSE) |
| 111 | `github.com/pkg/errors` | `v0.9.1` | `n/a` | BSD-2-Clause | [LICENSE](https://raw.githubusercontent.com/pkg/errors/v0.9.1/LICENSE) |
| 112 | `github.com/pmezard/go-difflib` | `v1.0.1-0.20181226105442-5d4384ee4fb2` | `5d4384ee4fb2` | BSD-2-Clause | [LICENSE](https://raw.githubusercontent.com/pmezard/go-difflib/5d4384ee4fb2/LICENSE) |
| 113 | `github.com/rivo/uniseg` | `v0.4.7` | `03509a98a092` | MIT | [LICENSE.txt](https://raw.githubusercontent.com/rivo/uniseg/03509a98a092b522b2ff0de13e53513d18b3b837/LICENSE.txt) |
| 114 | `github.com/rogpeppe/go-internal` | `v1.16.0` | `49d4e9ddb921` | BSD-3-Clause | [LICENSE](https://raw.githubusercontent.com/rogpeppe/go-internal/49d4e9ddb921430d6bb9ed28aeafc16676a18c65/LICENSE) |
| 115 | `github.com/ruudk/golang-pdf417` | `v0.0.0-20201230142125-a7e3863a1245` | `a7e3863a1245` | MIT | [LICENSE](https://raw.githubusercontent.com/ruudk/golang-pdf417/a7e3863a1245/LICENSE) |
| 116 | `github.com/schollz/progressbar/v3` | `v3.19.0` | `56ad4a7314ff` | MIT | [LICENSE](https://raw.githubusercontent.com/schollz/progressbar/56ad4a7314ff53af9772f6899dd3dc8bcdd33511/LICENSE) |
| 117 | `github.com/segmentio/asm` | `v1.1.3` | `n/a` | MIT | [LICENSE](https://raw.githubusercontent.com/segmentio/asm/v1.1.3/LICENSE) |
| 118 | `github.com/segmentio/encoding` | `v0.3.4` | `n/a` | MIT | [LICENSE](https://raw.githubusercontent.com/segmentio/encoding/v0.3.4/LICENSE) |
| 119 | `github.com/streadway/quantile` | `v0.0.0-20220407130108-4246515d968d` | `4246515d968d` | BSD-2-Clause | [LICENSE](https://raw.githubusercontent.com/streadway/quantile/4246515d968d/LICENSE) |
| 120 | `github.com/stretchr/objx` | `v0.5.2` | `307d0db21292` | MIT | [LICENSE](https://raw.githubusercontent.com/stretchr/objx/307d0db21292676ac9d469826525c3630f47f63a/LICENSE) |
| 121 | `github.com/stretchr/testify` | `v1.11.1` | `2a57335dc9cd` | MIT | [LICENSE](https://raw.githubusercontent.com/stretchr/testify/2a57335dc9cd6833daa820bc94d9b40c26a7917d/LICENSE) |
| 122 | `github.com/xo/terminfo` | `v0.0.0-20220910002029-abceb7e1c41e` | `abceb7e1c41e` | MIT | [LICENSE](https://raw.githubusercontent.com/xo/terminfo/abceb7e1c41eed2857facd9bbdaaa5ff8137d901/LICENSE) |
| 123 | `github.com/ysmood/fetchup` | `v0.2.4` | `d6ff68b12508` | MIT | [LICENSE](https://raw.githubusercontent.com/ysmood/fetchup/d6ff68b12508dcd4efdcd758f830782018ad148a/LICENSE) |
| 124 | `github.com/ysmood/goob` | `v0.4.0` | `n/a` | MIT | [LICENSE](https://raw.githubusercontent.com/ysmood/goob/v0.4.0/LICENSE) |
| 125 | `github.com/ysmood/gop` | `v0.2.0` | `96e10b89c180` | MIT | [LICENSE](https://raw.githubusercontent.com/ysmood/gop/96e10b89c180ccc0df56ee9c27ce2f4eddae60e7/LICENSE) |
| 126 | `github.com/ysmood/got` | `v0.40.0` | `abba87a7846a` | MIT | [LICENSE](https://raw.githubusercontent.com/ysmood/got/abba87a7846a0f03b3f6384549694a33873733b7/LICENSE) |
| 127 | `github.com/ysmood/gotrace` | `v0.6.0` | `n/a` | MIT | [LICENSE](https://raw.githubusercontent.com/ysmood/gotrace/v0.6.0/LICENSE) |
| 128 | `github.com/ysmood/gson` | `v0.7.3` | `c60042b432eb` | MIT | [LICENSE](https://raw.githubusercontent.com/ysmood/gson/c60042b432eb83a5b356d00e7c2db9813ac7e05f/LICENSE) |
| 129 | `github.com/ysmood/leakless` | `v0.9.0` | `92f99d503ecc` | MIT | [LICENSE](https://raw.githubusercontent.com/ysmood/leakless/92f99d503ecc69fba51c2717b516363359e53028/LICENSE) |
| 130 | `github.com/yuin/goldmark` | `v1.4.13` | `n/a` | MIT | [LICENSE](https://raw.githubusercontent.com/yuin/goldmark/v1.4.13/LICENSE) |
| 131 | `go.lsp.dev/jsonrpc2` | `v0.10.0` | `n/a` | BSD-3-Clause | [License in module archive](https://proxy.golang.org/go.lsp.dev/jsonrpc2/@v/v0.10.0.zip) |
| 132 | `go.lsp.dev/pkg` | `v0.0.0-20210717090340-384b27a52fb2` | `384b27a52fb2` | BSD-3-Clause | [License in module archive](https://proxy.golang.org/go.lsp.dev/pkg/@v/v0.0.0-20210717090340-384b27a52fb2.zip) |
| 133 | `go.lsp.dev/protocol` | `v0.12.0` | `n/a` | BSD-3-Clause | [License in module archive](https://proxy.golang.org/go.lsp.dev/protocol/@v/v0.12.0.zip) |
| 134 | `go.lsp.dev/uri` | `v0.3.0` | `n/a` | BSD-3-Clause | [License in module archive](https://proxy.golang.org/go.lsp.dev/uri/@v/v0.3.0.zip) |
| 135 | `go.uber.org/atomic` | `v1.9.0` | `n/a` | MIT | [LICENSE.txt](https://raw.githubusercontent.com/uber-go/atomic/v1.9.0/LICENSE.txt) |
| 136 | `go.uber.org/goleak` | `v1.3.0` | `31095c657c34` | MIT | [LICENSE](https://raw.githubusercontent.com/uber-go/goleak/31095c657c34bba405a8d480db27989aa5f60b9c/LICENSE) |
| 137 | `go.uber.org/multierr` | `v1.11.0` | `de75ae527b39` | MIT | [LICENSE.txt](https://raw.githubusercontent.com/uber-go/multierr/de75ae527b39a27afcb50a84427ec7b84021d5f4/LICENSE.txt) |
| 138 | `go.uber.org/zap` | `v1.27.0` | `fcf8ee58669e` | MIT | [LICENSE](https://raw.githubusercontent.com/uber-go/zap/fcf8ee58669e358bbd6460bef5c2ee7a53c0803a/LICENSE) |
| 139 | `golang.org/x/crypto` | `v0.57.0` | `3f62bf119e84` | BSD-3-Clause | [LICENSE](https://go.googlesource.com/crypto/+/3f62bf119e84c6e35e8518a2958089ade622d1a3/LICENSE?format=TEXT) |
| 140 | `golang.org/x/exp` | `v0.0.0-20260908205506-85c1c2202aba` | `85c1c2202aba` | BSD-3-Clause | [LICENSE](https://go.googlesource.com/exp/+/85c1c2202aba13ab812be55279024d8594344c1f/LICENSE?format=TEXT) |
| 141 | `golang.org/x/exp/shiny` | `v0.0.0-20241009180824-f66d83c29e7c` | `f66d83c29e7c` | BSD-3-Clause | [LICENSE](https://go.googlesource.com/exp/+/f66d83c29e7c4a8451c4e90bf298113efa5986a7/LICENSE?format=TEXT) |
| 142 | `golang.org/x/image` | `v0.26.0` | `0aed5e29b699` | BSD-3-Clause | [LICENSE](https://go.googlesource.com/image/+/0aed5e29b6991be91ccd8c7b739f820182e5d534/LICENSE?format=TEXT) |
| 143 | `golang.org/x/mobile` | `v0.0.0-20231127183840-76ac6878050a` | `76ac6878050a` | BSD-3-Clause | [LICENSE](https://go.googlesource.com/mobile/+/76ac6878050a2eef81867f2c6c21108e59919e8f/LICENSE?format=TEXT) |
| 144 | `golang.org/x/mod` | `v0.41.0` | `d0a27b2d4a48` | BSD-3-Clause | [LICENSE](https://go.googlesource.com/mod/+/d0a27b2d4a48460806692bf5c87fc157c3c65292/LICENSE?format=TEXT) |
| 145 | `golang.org/x/net` | `v0.59.0` | `540d04cfe502` | BSD-3-Clause | [LICENSE](https://go.googlesource.com/net/+/540d04cfe5028e2655754591a4d3e08c586809f2/LICENSE?format=TEXT) |
| 146 | `golang.org/x/sync` | `v0.23.0` | `f75267d8412f` | BSD-3-Clause | [LICENSE](https://go.googlesource.com/sync/+/f75267d8412fc1dfd12b343644a7ea46e4d9c85d/LICENSE?format=TEXT) |
| 147 | `golang.org/x/sys` | `v0.48.0` | `613e2570718e` | BSD-3-Clause | [LICENSE](https://go.googlesource.com/sys/+/613e2570718ecde85c04e69ebd5585c3881c442c/LICENSE?format=TEXT) |
| 148 | `golang.org/x/telemetry` | `v0.0.0-20260908163034-4bcc4b2ee518` | `4bcc4b2ee518` | BSD-3-Clause | [LICENSE](https://go.googlesource.com/telemetry/+/4bcc4b2ee518b727c591c4c8efd19bfaca66d618/LICENSE?format=TEXT) |
| 149 | `golang.org/x/term` | `v0.46.0` | `6226200ed12c` | BSD-3-Clause | [LICENSE](https://go.googlesource.com/term/+/6226200ed12cba417a9d9e799c2a7179d3fc0e27/LICENSE?format=TEXT) |
| 150 | `golang.org/x/text` | `v0.42.0` | `fafe4a06967e` | BSD-3-Clause | [LICENSE](https://go.googlesource.com/text/+/fafe4a06967e06550e69ee42787d9902845d2a3f/LICENSE?format=TEXT) |
| 151 | `golang.org/x/tools` | `v0.50.0` | `265dd1a6ecf0` | BSD-3-Clause | [LICENSE](https://go.googlesource.com/tools/+/265dd1a6ecf0ee85548c7a8d1787d25fc5675e06/LICENSE?format=TEXT) |
| 152 | `golang.org/x/tools/go/expect` | `v0.1.1-deprecated` | `9b68bc9966ee` | BSD-3-Clause | [LICENSE](https://go.googlesource.com/tools/+/9b68bc9966ee62cbe4704dea268ca17f0d2cd8a7/LICENSE?format=TEXT) |
| 153 | `golang.org/x/tools/go/packages/packagestest` | `v0.1.1-deprecated` | `9b68bc9966ee` | BSD-3-Clause | [LICENSE](https://go.googlesource.com/tools/+/9b68bc9966ee62cbe4704dea268ca17f0d2cd8a7/LICENSE?format=TEXT) |
| 154 | `golang.org/x/xerrors` | `v0.0.0-20200804184101-5ec99f83aff1` | `5ec99f83aff1` | BSD-3-Clause | [License in module archive](https://proxy.golang.org/golang.org/x/xerrors/@v/v0.0.0-20200804184101-5ec99f83aff1.zip) |
| 155 | `gonum.org/v1/gonum` | `v0.16.0` | `7826ba4358a7` | BSD-3-Clause | [LICENSE](https://raw.githubusercontent.com/gonum/gonum/7826ba4358a76646a8bd1f852201c4fed2c81c38/LICENSE) |
| 156 | `gonum.org/v1/plot` | `v0.15.2` | `dc3c73f2519e` | BSD-3-Clause | [LICENSE](https://raw.githubusercontent.com/gonum/plot/dc3c73f2519eaf9184b082f1d7b9274974683456/LICENSE) |
| 157 | `google.golang.org/protobuf` | `v1.36.11` | `96a179180f0a` | BSD-3-Clause | [LICENSE](https://go.googlesource.com/protobuf/+/96a179180f0ad6bba9b1e7b6e38d0affb0168e9a/LICENSE?format=TEXT) |
| 158 | `gopkg.in/check.v1` | `v1.0.0-20201130134442-10cb98267c6c` | `10cb98267c6c` | BSD-2-Clause | [LICENSE](https://raw.githubusercontent.com/go-check/check/10cb98267c6c/LICENSE) |
| 159 | `gopkg.in/yaml.v3` | `v3.0.1` | `n/a` | Apache-2.0 + MIT | [LICENSE](https://raw.githubusercontent.com/go-yaml/yaml/v3.0.1/LICENSE) |
| 160 | `honnef.co/go/tools` | `v0.1.3` | `n/a` | MIT + Apache-2.0 + BSD-3-Clause + BSD-2-Clause | [License in module archive](https://proxy.golang.org/honnef.co/go/tools/@v/v0.1.3.zip) |
| 161 | `k8s.io/klog/v2` | `v2.140.0` | `ef4b370a5578` | Apache-2.0 | [LICENSE](https://raw.githubusercontent.com/kubernetes/klog/ef4b370a5578b77a401416e4d12f5900cc8850cb/LICENSE) |
| 162 | `rsc.io/pdf` | `v0.1.1` | `n/a` | BSD-3-Clause | [LICENSE](https://raw.githubusercontent.com/rsc/pdf/v0.1.1/LICENSE) |

## Review exceptions

Eighteen modules have at least one entry outside MIT, BSD or Apache-2.0, including dual-license choices. See the [packaging checklist](THIRD_PARTY_NOTICES.draft.md) for unresolved cases. Keep any CUDA libraries out of the distribution pending review of applicable terms, including the [CUDA EULA and supplement](https://docs.nvidia.com/cuda/eula/index.html) observed in the study with an update dated 2026-01-26.

## Design references

The following repositories served as references. Before reusing code, verify permission for the exact revision and retain its full notices.

| Project | Public revision reviewed | Evidence |
|---|---|---|
| [`KEINOS/go-microgpt`](https://github.com/KEINOS/go-microgpt) | `211145f2b3bb71f36cce80db24313ac8ec2d0c1f` | MIT file observed. |
| [`karpathy/micrograd`](https://github.com/karpathy/micrograd) | `7bc720e951fe422b8f8814aa5aa1b64121d26b4c` | MIT file observed. |
| [`karpathy/minbpe`](https://github.com/karpathy/minbpe) | `1acefe89412b20245db5a22d2a02001e547dc602` | MIT file observed. |
| [`karpathy/llm.c`](https://github.com/karpathy/llm.c) | `f1e2ace651495b74ae22d45d1723443fd00ecd3a` | MIT file observed. |
| [`karpathy/nanochat`](https://github.com/karpathy/nanochat) | `92d63d4e8bb4df75c3b71618f31ddde2378b2bcd` | MIT file observed. |
| [`karpathy/autoresearch`](https://github.com/karpathy/autoresearch) | `228791fb499afffb54b46200aca536f79142f117` | MIT in README only. No license file found. Keep as reference only. |
| [`tinygrad/tinygrad`](https://github.com/tinygrad/tinygrad) | `fea5fa2fa3cda72bfe1c9b79f74fe489d3d7c0eb` | MIT file observed. |

For the separate, optional Python provider research see [RSH-02](unsloth/RSH_02_COMPATIBILITY.md).
