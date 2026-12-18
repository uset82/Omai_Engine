# OmAI Engine

OmAI Engine is an offline-first project for training small neural language models on data you control. The first milestone is a Go command-line workflow that can run on a CPU, save a model, and resume training without a network connection.

**Development stage** — This repository contains the engineering plan, proposed interfaces, research, and verification material. The training CLI and OmAI Studio are still in development. The checks below verify the public repository materials.

## What we are building

Imagine training on a folder of local text files, stopping halfway through, and picking up where you left off. The [technical plan](docs/architecture/engine/MASTER_TASK_PLAN.md) breaks that workflow into testable steps.

| Step | What the engine should demonstrate |
| --- | --- |
| Prepare data | Validate text and JSONL, create reproducible splits, and record how the tokenizer was built. |
| Train and evaluate | Check numerical results against CPU references, report held-out loss, and handle cancellation. |
| Save and resume | Verify checkpoint integrity and restore model and optimizer state without executing checkpoint code. |
| Generate | Reload a checkpoint and generate text locally with reproducible sampling settings. |

The design puts GoMLX behind a replaceable compute interface. GPU acceleration is optional. The planned Flutter desktop app, OmAI Studio, will use the verified CLI.

## Run the public checks

From the repository root, use Node.js 22 and Python 3.13 for the synthetic data checks.

```sh
node --test scripts/public.test.mjs
```

You can contribute from a single checkout. The public checks require no GPU, model weights, private datasets, or TheDelegator service.

## Find a task

Start with the [master task plan](MASTER_TASK_PLAN.md), then check [open issues](https://github.com/uset82/Omai_Engine/issues) for the task ID. For example, [SYN-01](MASTER_TASK_PLAN.md#t-syn-01) describes reproducible synthetic data, while [DAT-01](MASTER_TASK_PLAN.md#t-dat-01) covers the planned importer. Check availability before you start.

Read [how to contribute](CONTRIBUTING.md) for the fork and pull request process. The [project rules](rules.md) and [interface contracts](docs/contracts/CONTRACTS.md) explain which changes need agreement first. Please follow the [security policy](SECURITY.md) for sensitive findings.

## License

OmAI Engine is licensed under [Apache License 2.0](LICENSE).
