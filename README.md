# Templates

The index of my GitHub templates. I start new work from one of these templates, not from zero. This repo tracks each one as a git submodule, so I can browse, update, and keep them in step from one place.

## Layout

| Path | Holds |
| --- | --- |
| `templates/` | Bases to start a new project from |
| `tools/` | The shared tools: tabkit, which every template runs, and tabflow, which a repo can add |
| `scripts/` | Scripts that act on every submodule at once |

## Conventions

Every template follows one documentation convention and one toolchain. This repo exists to keep them the same in every template.

- **Simple English, no emoji.** This applies to every README, doc, comment, and `AGENTS.md`. tabkit checks it.
- **Each kind of doc has one place.** The README helps a reader choose the repo and start. `docs/` holds procedures and lookups. An ADR holds a decision.
- **One toolchain shape.** Nix pins every tool, and `just` runs every task. Every repo has the recipes `setup`, `format`, `lint`, `test`, `check`, and `ci`, and its git hooks and CI workflow both run `just ci`.
- **One machine.** Every repo is built and tested on one Linux x86-64 laptop. It may work elsewhere with small changes, and those changes belong to the team that adopts it. No repo keeps a list of supported or unsupported systems, and no file works around another OS or CPU.
- **No template history in a copied file.** A file that a project copies states only the present: no date of a check, no log, and no changelog. Git holds the history, and a project never copies git. TPL-0000 of each template holds the rule.
- **The size depends on the kind of repo.** A rule that is right for a platform is too heavy for a small template.

| Size | Repos | README sections | ADRs | Requirements |
| --- | --- | --- | --- | --- |
| Platform | `sovereign-platform-template`, `nextjs-mvp-template` | Platform, per ADR-0001 | A full set, with the shared toolchain ADRs 0100 to 0105 | ADR-0602 and requirements files with IDs that tests cite |
| Template | The other templates | Template, per ADR-0001 | 0000 foundations, 0001 doc rules, the shared toolchain ADRs 0100 to 0105, 0110 for the language and its tools, and the platform number for any other topic, such as 0300 for data | The rule in ADR-0001 only. The sample has no requirements file |

### Where the convention lives

| Source | Holds |
| --- | --- |
| [github-project-template](https://github.com/tabmadi/github-project-template) | The files that every repo copies: ADR-0001, the configs in `.config/`, the GitHub forms, and the label set |
| [tabkit](https://github.com/tabmadi/tabkit), in `tools/` | The shared code: the rules and generators, the dev shell, the git hooks, the checks, the opt-in modules for templates, Bun, Go, and shell, and the NixOS modules |
| ADR-0001 in `sovereign-platform-template` | The long form of the doc rules, for a platform |
| [agent-template](https://github.com/tabmadi/agent-template) | The agent layer: ADR-0800, the session guide, and the sections of `AGENTS.md`. A repo that agents work in pins this template |

### Keeping the copies in sync

Text that a person reads is copied into each repo, so the repo stands on its own. Code that runs is shared: tabkit ships it, each repo pins a tag, and its gate decides when to move. Renovate keeps the pins current.

To change a copied rule:

1. Change it in its source repo first.
2. In the same pass, apply the change to every repo of that size.
3. Run `scripts/check-drift.sh`. It fails when a shared file of a template on the Nix baseline differs from github-project-template. A platform keeps its long form of ADR-0001, and only its section of shared terms must match. A platform can also add its own package rules and custom managers to `.github/renovate.json`, and the rest must match. Any template can add its own lines after the shared lines of `.gitattributes`.

## Templates

| Template | Size | Description |
| --- | --- | --- |
| [github-project-template](https://github.com/tabmadi/github-project-template) | Template | The language-agnostic base: community files, issue and PR forms, the pinned toolchain, git hooks, the CI gate, and the doc rules |
| [go-template](https://github.com/tabmadi/go-template) | Template | Go with the Standard Go Project Layout, every `golangci-lint` linter, and a static binary |
| [python-template](https://github.com/tabmadi/python-template) | Template | Python with the `src` layout, `uv`, `ruff` with every rule, `pyrefly`, and `pytest` |
| [agent-template](https://github.com/tabmadi/agent-template) | Template | python-template with the agent layer: tabflow in the dev shell, ADR-0800 for the workflow, one session guide, a register of outward actions, and an `AGENTS.md` with fixed sections |
| [php-template](https://github.com/tabmadi/php-template) | Template | PHP command-line projects and packages with Composer, Mago, and PHPUnit |
| [laravel-template](https://github.com/tabmadi/laravel-template) | Template | A Laravel app with Blade, SQLite, Larastan, and sandboxed Nix checks |
| [ts-template](https://github.com/tabmadi/ts-template) | Template | TypeScript on Bun with Biome and a strict `tsconfig`, and no build step |
| [nextjs-mvp-template](https://github.com/tabmadi/nextjs-mvp-template) | Platform | A Next.js modular monolith for one product, one deployable, and one team, with ADR-driven docs. It runs at a provider, or on one NixOS machine of your own |
| [sovereign-platform-template](https://github.com/tabmadi/sovereign-platform-template) | Platform | A self-hosted platform monorepo, with every reusable decision recorded as an ADR and enforced in CI |

### Self-hosted: which template

One rule draws the line. One machine without an orchestrator is the `self-hosted` mode of `nextjs-mvp-template`. More than one machine, or Kubernetes, is `sovereign-platform-template`.

## Tools

A template runs this code through a pinned tag, never through these checkouts. A change here reaches a template only when the template moves its pin.

| Tool | Description |
| --- | --- |
| [tabkit](https://github.com/tabmadi/tabkit) | One versioned repository for the custom rules and generators, the shared Nix toolchain, opt-in flake modules, and opt-in NixOS modules |
| [tabflow](https://github.com/tabmadi/tabflow) | The work of AI agents and a person, through a GitHub board and a Todoist inbox. agent-template holds it in its dev shell, per ADR-0800 |

## Scripts

| Script | Does |
| --- | --- |
| `scripts/commit-all.sh "message"` | Commits all changes, staged, unstaged, and untracked, in every submodule and then in this repo, with one message |
| `scripts/push-all.sh` | Pushes the current branch of every submodule with its annotated tags, such as a tabkit release, and then this repo |
| `scripts/check-drift.sh` | Compares the shared files of every template on the Nix baseline with github-project-template, and agent-template with python-template |

## Getting started

Clone with the submodules:

```bash
git clone --recurse-submodules git@github.com:tabmadi/templates.git
```

In a clone without them, fetch them:

```bash
git submodule update --init --recursive
```

## Updating submodules

Pull the latest commits of every template:

```bash
git submodule update --remote --merge
```

Pull the latest commits of one template:

```bash
git submodule update --remote templates/go-template
```

## Adding a template

```bash
# A template
git submodule add git@github.com:tabmadi/<name>.git templates/<name>

# A tool
git submodule add git@github.com:tabmadi/<name>.git tools/<name>
```

For a template, choose its size from [Conventions](#conventions), and give its README the sections that ADR-0001 sets for that size. Add a row to the matching table, and commit both `.gitmodules` and the new submodule pointer.

## License

See [LICENSE](LICENSE).
