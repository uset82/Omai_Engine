# C18 · Conformance and review guide

**Phase 0 proposal.** Use this document to review the [worker protocol](PROTOCOL.md) and [adapter manifest](ADAPTER_MANIFEST.md). The fixtures describe format and ordering only. They contain invented package versions, a tiny fictional architecture, illustrative digests, timestamps, weights metadata, token IDs and scores. They do not include a dataset, weights, executable, working environment or experimental results.

## Reading the examples

Each request starts a new child process. In the example transcripts, `request` and `cancel` are host-to-worker. Other frames are worker-to-host. Split by request ID and direction before replay. Never send an entire bidirectional transcript to one stdin. Line numbers are 1-based. Success assumes EOF, no surviving descendants and exit 0 after each result.

- [Resolved training plan](examples/plan.json) binds the comparison inputs. This shortened transcript selects two optimizer steps to show ordering within the proposed 20-step cap.
- [Successful exchange](examples/success.jsonl) covers discovery (1–2), training (3–7), fresh-process generation (8–9) and test evaluation (10–11). One unchanged installation is assumed for the session. The two scores in the [candidate manifest](examples/adapter_manifest.json) illustrate validation before and after training.
- [Post-reload report](examples/held_out.json) binds the evaluation outcome to the unchanged manifest. The fixture results are 32/32 = 1, 24/32 = 0.75 and 28/32 = 0.875 nats per supervised token.
- [Valid failure exchanges](examples/failures.jsonl) show user cancellation (1–3, exit 130) and a corrupted payload detected on reload (4–5, exit 7). Only one operation terminal appears for the request and its control frame combined.
- [Invalid replacements](examples/invalid.jsonl) contains one test descriptor per line. For each case, begin with a clean copy of `<transcript>.jsonl`. Replace the single named `replace_line` with `frame`. Expect rejection at that line, even if the remaining rows would otherwise succeed. Never publish or return success from the mutated exchange.

The plan and manifest **file** hashes in the transcripts are real SHA-256 values of the supplied JSON bytes with final LF. The nested data, environment, model, template and payload hashes are illustrative. Only the wire shape and cross-references can be checked with these fixtures. A real loader must reject missing files or an unapproved synthetic inventory. The local Git attributes preserve LF on Windows.

## Phase 0 document checks

Run these checks from the repository root.

```powershell
node --test scripts/public.test.mjs
Get-FileHash -Algorithm SHA256 lanes/codex/C18/examples/plan.json
Get-FileHash -Algorithm SHA256 lanes/codex/C18/examples/adapter_manifest.json
```

Verify that the plan digest matches the train request and manifest, that the train result, generation, evaluation and report reference the same manifest bytes, and that the embedded plan equals the separate plan. Confirm the event count, sequence numbers, target dimensions, score arithmetic, example directions and mutation sites.

## Negative vectors for future approved implementations

| Condition | Expected observation |
|---|---|
| `unknown_version`, `untrusted_shell`, `bad_digest`, `invalid_path_id`, `invalid_split` | Reject prior to dispatch or model load. Never convert a path, command or remote reference into a launch argument. |
| `wrong_sequence`, `wrong_request`, `changed_adapter`, `missing_holdout_tokens`, `bad_retry` | Host rejects the response as `worker_protocol`. No result is committed. |
| Duplicate JSON key, invalid Unicode, BOM, CRLF, nesting 17, 65,537 bytes before LF, NaN, or EOF before LF | Fail framing or schema validation. Test exact legal bounds too. |
| No terminal, two terminals, output after terminal, nonzero exit after result, or timeout with inherited open pipes | Single host failure. Terminate descendants, clean staging and release only owned leases. |
| Cancellation before first event, mid-update, after candidate and before rename, or after rename | First three cases publish nothing. After rename, retain the completed adapter. A blocked stdin cannot disable the kill timer. |
| Missing provider, incompatible protocol, inventory drift, unapproved model revision or missing tokenizer | Return explicit unavailable or incompatible error. No network resolution or automatic switch to another provider. |
| Nested lease, busy GPU, RAM shortage, disk reserve breach or device cap exceeded | Reject or stop safely. Preserve a live owner's lease and any previously committed output. |
| One changed payload byte, swapped tokenizer, duplicate file descriptor, local path in config, traversal, reparse point, hard link or unexpected file | Reject before publication or load. Keep the previous registry intact. |
| Truncated header, integer overflow, wrong LoRA rank or orientation, unexpected key, extra tensor, overlapping offsets, NaN, pickle or absent frozen base | Reject without executable deserialization. Never substitute the native checkpoint reader. |
| Same instruction crosses splits, mismatched chat template, shifted mask error, missing target, zero denominator or test exposed while training | Fail data or score validation. Withhold qualification. |
| Publication interrupted before final rename, concurrent ID creation or failed antivirus retry | Readers see either the old complete content or no new ID. Never overwrite the winner. |
| Unavailable Python with native CLI, disabled network, telemetry attempt or unexpected inherited credential | Native regression suite remains green. Egress attempts or credential exposure fail provider qualification even if training succeeded. |

## Execution remains gated

Only documentation and synthetic format checks apply now. No test above authorizes a worker, install, model acquisition, hardware operation or package change.

Before X-08 require G-MVP acceptance (AT-01–AT-12, CMP-06 report or documented skip, BEN-01 and project owner approval), approved ADR-018 and C18, RSH-02 evidence, D12, specific dependency, model, download, storage and compute permissions, a distinct X-08 assignment, authorized paths and working C9 leases. No native phase or Flutter decision substitutes for those approvals.

If a pilot is authorized, first check CPU FP32 reference math, then demonstrate actual CUDA execution. Run only the permitted environments sequentially on identical frozen inputs. Stop on non-finite loss or gradients, deadline or resource breach. Record frozen base and trainable weight checks, validation before and after, held-out evidence, greedy reload IDs, measured tokens and elapsed training time, wall time, peak RAM and VRAM, disk, offline behavior and any compatibility failure. An Unsloth failure must remain visible if the separately approved PEFT fallback is tested.

Require nonzero finite learning signals, changed adapter parameters, unchanged frozen weights, lower validation loss, identical probe IDs after reload, independently verified offline operation and a clean native regression suite. A passing pilot goes to independent X-10 reproduction before X-09 integration. Approval of these draft formats alone qualifies no provider.
