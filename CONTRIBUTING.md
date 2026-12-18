# Contributing to OmAI Engine

You can propose changes from a personal fork. The repository owner, `uset82`, handles integration at launch. No invitation or private coordination account is required to submit a pull request.

## 1. Agree on a task

1. Choose a task in the [master task plan](MASTER_TASK_PLAN.md). Read the prerequisites, acceptance criteria, and [project rules](rules.md). A planned task may depend on unfinished work.
2. Search [issues](https://github.com/uset82/Omai_Engine/issues) and [pull requests](https://github.com/uset82/Omai_Engine/pulls) by task ID, including closed work. Comment on the existing issue or open a task request if none exists. Describe the files you expect to change and how you will test the result.
3. Wait for the maintainer to confirm the scope is available before implementing it. The maintainer checks existing reservations in TheDelegator. This keeps public and internal contributors from editing the same feature in parallel.

For a reproducible defect, use the bug report form. If it affects security or exposes private data, follow [SECURITY.md](SECURITY.md) instead.

## 2. Work in one checkout

Fork the repository on GitHub and clone your fork once. If you already have a checkout, reuse it. Create a topic branch from the latest public `main`. A branch name such as `syn-01/fixture-coverage` makes its task easy to find.

- Keep changes within the agreed scope. If the work overlaps another task, discuss the overlap in the issue before expanding it.
- Follow the [contract status](docs/contracts/CONTRACTS.md) for any format or interface you touch. Propose a breaking change and its migration before editing a shared contract.
- Use small synthetic examples that you have permission to publish. Keep personal data, machine-specific paths, credentials, model weights, and private coordination records out of commits.
- Keep agents and IDEs in the same project root. Use a unique system temporary directory for isolated checks and remove only the files your check created.
- Describe any new dependency, its license, and why it is necessary before adding it.

## 3. Show how you verified the change

Run the [public checks](README.md#run-the-public-checks) from the repository root, then run the tests specified by the task. For a bug fix, include a minimal case that fails before the change and passes afterward. For numerical changes, include the reference values, tolerances, and observed error.

Record the tested commit, commands, results, and anything you could not test. For documentation changes, verify the links and commands you changed. Inspect the full diff before pushing your branch to your fork.

## 4. Open a pull request

Target `uset82/Omai_Engine` on `main`. Include the task ID in the title and link the issue in the description. Explain what a reviewer can reproduce and any remaining limitations. Use a draft while checks are incomplete.

Update the same branch for review feedback. Rerun affected tests when the commit changes. The maintainer reconciles accepted work with the plan after integration. Leave generated progress indicators to the coordinator.

By contributing, you agree to make your contribution available under the project's [Apache License 2.0](LICENSE).
