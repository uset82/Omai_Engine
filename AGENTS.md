# Working on OmAI Engine

Follow [the project rules](rules.md) and [contribution guide](CONTRIBUTING.md). Public contributors use issues and pull requests. The public checks run without private credentials or a coordination service.

## On start or CONTINUE

1. Read the issue and its entry in the [master task plan](MASTER_TASK_PLAN.md). Check [decisions](docs/decisions/DECISIONS.md), [contracts](docs/contracts/CONTRACTS.md), prerequisites and the agreed file scope. Maintainer agents must also check the live assignment, checkpoint and review requests in TheDelegator.
2. Confirm the repository root, branch and working changes with `git rev-parse --show-toplevel`, `git branch --show-current` and `git status --short --branch`. Preserve existing edits. Use one project folder per device. Never create a second checkout alongside it. Clean up your own isolated test outputs under the system temporary directory.
3. Resume the first eligible action in the confirmed scope. While offline, keep work within the existing reservation. If blocked, record the missing prerequisite and who can resolve it. Continue other authorized work without taking over another contributor's files.
4. Run `node --test scripts/public.test.mjs`, task-specific checks and `git diff --check`. Inspect the diff for unrelated changes and private data. Record the tested commit, results, limitations and remaining work in the existing issue or handoff.
5. Use the same task and branch for corrections. Leave independent review, integration and progress publication to their authorized owners. A passing test never grants a new permission.

Continue until the agreed work is verified or no eligible action remains. Do not create duplicate plans, edit generated progress, launch other IDEs or grant yourself access. Obtain specific authorization before installing dependencies, downloading models, running GPU or provider experiments, or publishing changes.
