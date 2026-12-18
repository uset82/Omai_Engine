# Rootless AI cells

Every OmNode must be able to start, work and recover using its own resources and permissions, even if every neighbor disappears. Two isolated groups may keep different models indefinitely. Reconnecting establishes an opportunity to collaborate. It gives neither group authority over the other's knowledge or model registry.

This is a future design boundary for Phase 5. The local Go/GoMLX engine, CLI, checkpoint format, MVP milestones and later Studio workflow remain unchanged. The [interface proposal](../../../docs/architecture/engine/CONTRACTS_V1_PROPOSAL.md) leaves C17 pending verified OmTrek contracts. External collaboration stays disabled until the required contracts and explicit human permissions are verifiable. No dependency or network experiment is approved by this document.

## Local control

The ecosystem must operate without a permanent root, master node, central scheduler, central parameter server or single discovery service. A requester may coordinate one job for a bounded time. The job can expire without stopping other work.

| Boundary | Local decision | When peers disappear |
| --- | --- | --- |
| Execution | Use authorized local data, complete models and available resources. Keep recovery and the active registry local. | Continue supported operations. Report unavailable capabilities explicitly. |
| Discovery | Start with no sockets or announcements. Once authorized, accept multiple independent invitations or scoped discovery. Cache observations with expiry. | Expire stale entries and bound retries with jitter. A missed response cannot prove permanent departure. |
| Gossip | Share only permitted announcements. Include an identifier, issuer, local version, expiry and hop limit. Bound size, rate, forwarding and deduplication. | Drop malformed, stale or duplicate messages. No node needs a global membership list. |
| Negotiation | Match operation, version, role, exact model, format, precision, memory, time and network budget. Reserve capacity locally. | Decline incompatible requests and release reservations on timeout, cancellation or completion. |
| Ownership | Keep user and node records separate. Track provenance, licensing, base version, contributions and permissions. Validate candidates in isolation. | Preserve divergent versions and the previous working model. Require explicit local adoption. |

Without a reachable contact a cell cannot discover a disconnected group. Each node's neighborhood is a partial observation, even after connectivity returns.

## Authorization and data handling

1. Before discovery, require human authorization for scope, recipients, duration and information categories. Even a capability announcement can disclose a model. Keep public discovery, telemetry and transport off by default.
2. Before accepting, sending, forwarding or retrying work, check the applicable OmID, OmNode, OmVFS and OmTrekOS contracts against authorized sources. Verify identity, resource, operation, expiry, revocation and audit semantics for each party. A transport peer ID or an idle GPU confers no permission. Require separate consent for further delegation.
3. When the required contract cannot be verified, return `ErrIntegrationUnavailable` for the affected capability. If a partition prevents a mandatory permission or revocation check, suspend that collaboration. Record a minimal reason without sensitive data. Never reroute to evade a denial.
4. Exclude datasets, prompts, secrets, private identifiers, paths, artifacts, activations, gradients and weights by default. Permission to exchange metadata covers none of these. Bound allocations before decompression and validate non-executable formats, dimensions, finite values, provenance and rights.
5. On revocation, stop new transfers, cancel pending work, invalidate permissions and release resources. A sender cannot guarantee deletion of copies already disclosed to a peer. Address that risk before disclosure. Removing the networking component must leave the local CLI usable.

## Partitions and retries

Suppose A and B evaluate a synthetic dataset while C trains independently offline. If B disconnects, A expires its reservation and reports partial coverage. C can finish without A or B. On reconnection, each cell checks current permissions and capabilities before requesting permitted metadata.

Distinguish job generations across restarts. Deduplicate by operation, version and contribution, even across different routes. Reject late results from closed generations. If a deduplication record has expired, require a fresh authorized operation. Preserve conflicting branches. Local clocks, popularity and model names cannot establish lineage.

## Optional collaboration

**Evaluation** is the first candidate. Partition a synthetic evaluation into idempotent units sharing a model revision, tokenizer, metric and dataset split. Check coverage and duplicates before combining counts and denominators. Report missing units. This approach avoids exchanging weights.

**Inference** should try a bounded request to a compatible full replica only when the input and result are authorized. Splitting layers requires complete coverage, matching versions, shapes, types, tokenization and cache state. Every hop, activation and replay needs permission. Abandon a broken route at its deadline. A private local request must never silently become a remote request.

**Training** requires a finite cohort per round, a common objective, the same verified base hash, semantic parameter alignment, matching architecture, shapes, types, tokenizer, vocabulary, loss, normalization, algorithm version, starting step, optimizer rules, rights and staleness limits. Matching shapes alone cannot justify merging arbitrary checkpoints, optimizer states, adapters or unrelated models.

For a controlled study of approved deltas from a common base, consider `θ′ = θ₀ + Σ(nᵢ Δᵢ) / Σ nᵢ`. Define, validate and cap each positive sample count in advance. Reject overlapping or repeated contributions, zero denominators, nonfinite values, changed bases and unexpected senders. Close incomplete rounds without applying a result. A changed cohort starts a new generation. Validate any candidate independently before local adoption.

Pairwise averaging is separate from metadata gossip. A fixed group with symmetric communication and doubly stochastic mixing can preserve the mean. One-way delivery, replay or churn can break that invariant. Persistent partitions may preserve distinct group means forever.

## Design references

| Reference | Useful mechanism | Constraint for OmAI |
| --- | --- | --- |
| Hivemind 1.1.12 ([MIT](https://raw.githubusercontent.com/learning-at-home/hivemind/1.1.12/LICENSE)) | [Expiring DHT records](https://raw.githubusercontent.com/learning-at-home/hivemind/1.1.12/hivemind/dht/dht.py) and [temporary groups](https://raw.githubusercontent.com/learning-at-home/hivemind/1.1.12/hivemind/averaging/matchmaking.py) for coordinated averaging. | Joining an existing group needs a reachable contact. Cached information can be stale. Keep startup independent of peer state and Python. |
| P2PFL v0.4.3 ([GPL-3.0-only](https://raw.githubusercontent.com/p2pfl/p2pfl/v0.4.3/pyproject.toml)) | [Sample-weighted FedAvg](https://raw.githubusercontent.com/p2pfl/p2pfl/v0.4.3/p2pfl/learning/aggregators/fedavg.py) and bounded round selection. | Disconnected groups can select different participants. Use as a conceptual reference. Exclude automatic model propagation and [pickle decoding](https://raw.githubusercontent.com/p2pfl/p2pfl/v0.4.3/p2pfl/learning/compression/manager.py). |
| Petals v2.2.0 ([MIT](https://raw.githubusercontent.com/bigscience-workshop/petals/v2.2.0/LICENSE)) | [Routing across remote blocks](https://raw.githubusercontent.com/bigscience-workshop/petals/v2.2.0/src/petals/client/routing/sequence_manager.py) and [cache reconstruction by replay](https://raw.githubusercontent.com/bigscience-workshop/petals/v2.2.0/src/petals/client/inference_session.py). | Missing layers break coverage. Extra hops expose intermediate data and increase latency. Evaluate full replication first. |
| DecentralizePy a5d46be ([MIT](https://raw.githubusercontent.com/sacs-epfl/decentralizepy/a5d46be907bc745652d5482c34117be388324439/LICENSE)) | [Degree-based mixing](https://raw.githubusercontent.com/sacs-epfl/decentralizepy/a5d46be907bc745652d5482c34117be388324439/src/decentralizepy/sharing/Sharing.py) weights each neighbor by `1/(1+max(dᵢ,dⱼ))` and keeps the residual locally. | [Waiting for neighbors](https://raw.githubusercontent.com/sacs-epfl/decentralizepy/a5d46be907bc745652d5482c34117be388324439/src/decentralizepy/node/DPSGDNode.py) can stall a round. Simulate timeouts and churn before considering live peers. |
| go-libp2p v0.54.0 ([MIT](https://raw.githubusercontent.com/libp2p/go-libp2p/v0.54.0/LICENSE)) | Optional Go transport with [resource controls](https://raw.githubusercontent.com/libp2p/go-libp2p/v0.54.0/core/network/rcmgr.go). | Review [listener and relay defaults](https://raw.githubusercontent.com/libp2p/go-libp2p/v0.54.0/defaults.go). Limit transports, addresses and recipients to approved scopes. Review any DHT or gossip dependency separately. |

[Koloskova et al., ICML 2020](https://proceedings.mlr.press/v119/koloskova20a.html) analyze decentralized SGD with local updates and changing connectivity. Their analysis assumes a fixed participant set, common coordinates and contraction of expected squared disagreement over mixing windows under additional regularity and noise assumptions. A permanent partition can defeat global contraction. The result gives no general guarantee for arbitrary churn, asymmetric delivery, AdamW or independently trained models.

## Evidence required before adoption

- Verify actual contracts and test denial, expiry, revocation, audit and withdrawal. Keep collaboration disabled if verification fails.
- First simulate peers locally with synthetic data and zero network traffic. Exercise loss of all contacts, partitions, reconnection, duplicates, reordering, expiry, restarts and cancellation. Require bounded queues, local progress and preserved versions.
- Compare distributed evaluation with the same local split. Inject refusals, requester loss and late results. Require accurate coverage, zero duplicate applications, zero unauthorized transfers and released resources.
- Compare local SGD, pairwise mixing and sample-weighted averaging under documented assumptions. Two equally weighted values 0 and 2 should average to 1. During a permanent partition they may remain distinct. Test incompatible lineage, nonfinite values, excessive weights and replay. Measure disagreement and the worst local validation result.
- For inference, compare a complete replica and a split route against local output. Inject a missing block, lost cache and revocation before forwarding. Record error, median and p95 latency, bytes, memory, retries and cancellations. Require an explicit failure or a result within the approved tolerance.

Before any live trial, review exact revisions, maintenance, transitive dependencies, licenses, notices, published vulnerabilities, data rights and Windows compatibility. Set resource and network limits and obtain authorization from each participant. These are proposed checks. No runtime measurements, privacy guarantees or deployment approvals are implied.
