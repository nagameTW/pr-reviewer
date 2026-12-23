<div align="center">
  <h1>PR Reviewer</h1>
  <p>
    <a href="https://github.com/nagameTW/pr-reviewer/actions/workflows/ci.yml"><img src="https://github.com/nagameTW/pr-reviewer/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
    <a href="./LICENSE"><img src="https://img.shields.io/github/license/nagameTW/pr-reviewer?style=flat-square&logo=opensourceinitiative&logoColor=white&color=3DA639" alt="License"></a>
    <a href="#requirements"><img src="https://img.shields.io/badge/bash-3.2%2B-4EAA25" alt="bash 3.2+"></a>
  </p>
  <p><a href="README.md">English</a> | <a href="README.zh-TW.md">繁體中文</a></p>
</div>

pr-reviewer reviews GitHub pull requests on your own machine with your Claude Code login, and posts the result as one comment. It needs no GitHub Action, no webhook and no repo admin rights.

<p align="center">
  <img src="docs/images/demo.gif" alt="Recording of a terminal and a PR page. prreview once reviews a test PR and posts a comment with the verdict Changes requested and three blocking findings, one of them a CRITICAL SQL injection. After two fix commits, the last comment says Approved." width="600">
</p>

It watches the repos you list. One round is one pass that picks the PRs to review and posts the comments. In a round, for each new head (the newest commit) of an open PR from a [trusted author](docs/operations.md#whose-prs-it-reviews), it asks headless [Claude Code](https://code.claude.com/docs/en/overview) for a review. Then it posts one comment with a verdict (Approved or Changes requested) and the findings.

Comments come from your own `gh` account. To post under a separate bot name, you can set up a [GitHub App](docs/github-app.md), which is an account that GitHub gives to a program. The [demo page](docs/demo.md) describes the run in the recording and shows a full comment.

## Safety and cost

[SECURITY.md](SECURITY.md) and [docs/trust-cost-limits.md](docs/trust-cost-limits.md) have the details.

- It only comments. It never approves a PR and never merges one.
- The model can only read. It gets `Read`, `Grep` and `Glob` in a separate working directory (a git worktree) of each PR. The PR code never runs.
- Run it on a machine only you use. The service runs with your `gh` login and your Claude Code login.
- It sends the code of each PR it reviews to Anthropic, through Claude Code.
- It writes to `~/pr-reviewer`, `~/.local/bin/prreview`, and the `pr-reviewer` folders in `~/.config`, `~/.cache` and `~/.local/state`. `prreview start` also adds a background service for your user. [How to remove it](docs/operations.md#removing-it).
- By default it skips fork PRs whose author is not on your trusted list. `prreview once --pr` reviews any PR you name, and the [setting](#settings) `PRREVIEW_GATE_FORK_PRS=1` reviews all fork PRs ([the rule](docs/trust-cost-limits.md#trust)).
- It uses your Claude Code login, so reviews count against your usage limits. Reviewing the demo PR cost $0.54 for round 1 and $1.14 for three rounds.

## Status and limits

- Pre-1.0. Anything can change between versions. Read [CHANGELOG.md](CHANGELOG.md) before you upgrade.
- No one has counted how many bugs it finds or how many false alarms it raises.
- GitHub only. It runs on macOS, Linux and WSL2. CI does not test WSL2.
- Use another tool when you need a required check that blocks a merge, when several people share one Claude login, or when the code may not go to Anthropic. [docs/comparison.md](docs/comparison.md) compares the options.

## Requirements

- macOS or Linux. On Windows, it runs inside WSL2.
- bash 3.2 or newer. The `/bin/bash` that macOS ships works.
- [gh](https://cli.github.com/) 2.63.0 or later and [Claude Code](https://code.claude.com/docs/en/overview) 2.1.305 or later. Both must be logged in.
- `git`, `jq`, `curl`, `openssl` and `flock`. Also one timeout command (`timeout` or `gtimeout`) and one SHA-256 command (`sha256sum`, `gsha256sum` or `shasum`).
- On Linux, systemd 240 or newer for the background service.

`prreview setup` checks every item and prints the install command for your system. See [Install the tools](docs/install.md#install-the-tools).

## Quick start

Using a coding agent? Give it [docs/agent-install.md](docs/agent-install.md).

**1. Get the code and put `prreview` on your `PATH`** ([details](docs/install.md#1-get-the-code)).

```bash
git clone --branch v0.3.0 https://github.com/nagameTW/pr-reviewer.git ~/pr-reviewer
```

Git prints a note about a "detached HEAD". That is expected for a release. Then add the command. You can run this step again at any time:

```bash
mkdir -p ~/.local/bin && ln -sf ~/pr-reviewer/prreview ~/.local/bin/prreview
```

Check that it works:

```bash
prreview version
```

Expected output:

```text
prreview 0.3.0
```

If you see `command not found: prreview` or `prreview: command not found`, run the next command to add `~/.local/bin` to your `PATH`. Then open a new terminal. In bash, write `~/.bashrc` in place of `~/.zshrc`.

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc
```

On macOS, do not clone into `~/Documents`, `~/Desktop`, `~/Downloads` or iCloud Drive. The service cannot read those folders.

**2. Run the setup.** It asks one question at a time, and Enter keeps the value in brackets. List at least one repo that you own. At **Background service**, answer `n`.

```bash
prreview setup
```

**3. Review one test PR** from a listed repo. Replace `you/repo#12` with your PR. This makes real model calls and posts a comment as your `gh` account. When it succeeds, the terminal prints the link of the comment and then a `ROUND USAGE` line with the cost.

```bash
prreview once --pr you/repo#12
```

**4. Start the service.**

> [!WARNING]
> The first round reviews every open non-draft PR from a trusted author in each listed repo. It comments on each PR as your `gh` account. Each review costs model usage. Until you trust the tool, list only repos that you own.

```bash
prreview start
```

`prreview status` shows the state and `prreview logs -f` follows the log ([details](docs/install.md#4-start-the-service)).

## Everyday commands

| Command | What it does |
| --- | --- |
| `prreview repos add owner/repo`, `prreview repos remove owner/repo` | Change the repos under review |
| `prreview set <name> <value>`, `prreview get <name>`, `prreview unset <name>` | Change, read or reset a setting |
| `prreview once`, `prreview run` | Run one round, or keep running rounds, in this terminal |
| `prreview once --pr owner/repo#12` | Review that one PR now, a fork PR included |
| `prreview stop`, `prreview start`, `prreview restart` | Control the background service |
| `prreview status`, `prreview logs -f` | Show the state and the skipped PRs. Follow the log |
| `prreview checks` | List, add or remove review items |
| `prreview uninstall` | Remove the background service. The settings stay |
| `prreview version` | Print the version |
| `prreview <command> --help` | Print the usage of one command |

To remove everything, see [Removing it](docs/operations.md#removing-it).

## Upgrading

Replace `vX.Y.Z` with a version from the [releases page](https://github.com/nagameTW/pr-reviewer/releases).

```bash
cd ~/pr-reviewer
git fetch --tags origin
git checkout vX.Y.Z
./prreview setup
```

Press Enter at every question to keep your answers. See [Upgrading](docs/install.md#upgrading) for what changes between versions.

## How a review works

The reviewer checks the diff against a checklist of 13 items. Each item is one file in [checks/](checks/).

| Item | Looks for |
| --- | --- |
| 1 Correctness | Bugs, unhandled inputs, broken callers, concurrency faults |
| 2 Security | Injection, authorization gaps, crypto and secrets, data exposure |
| 2b AI-agent security | Prompt injection, unchecked model output, an AI agent given more power than it needs |
| 3 Sensitive data | Real addresses, host names, tokens or credentials |
| 4 Project constraints | Rules the repo wrote down for itself |
| 5 Tests | CI weakened, a bug fix with no test, weak assertions |
| 6 Design | Over-engineering, a change in the wrong place |
| 7 Doc sync | Docs that still describe the old behavior |
| 8 Dependencies | A dependency that is not declared or not pinned like the rest |
| 9 Evidence-first | A rule of thumb, limit, model choice or prompt change with no measurement |
| 10 Tool surface | Tools a model can call that are too broad or need no approval |
| 11 Acceptance | A requirement of the linked issue that the diff does not deliver |
| 12 Half-fixes | The same defect left in a similar place, such as a sibling file or function |

Each finding has a severity: CRITICAL, HIGH, MEDIUM or LOW, from highest to lowest. CRITICAL and HIGH findings make the verdict Changes requested. MEDIUM and LOW findings are listed and do not change it. The verdict is text in the comment. It is not a GitHub review state. [docs/how-it-reviews.md](docs/how-it-reviews.md) describes the checklist, each step of a round and what the reviewer leaves out. It also has [diagrams](docs/how-it-reviews.md#diagrams). You can [add, remove or change items](docs/configuration.md#adding-your-own-checks).

## Settings

`prreview setup` writes your settings to `~/.config/pr-reviewer/config`. An environment variable (a value set in your shell) of the same name overrides the file, except `PATH`: the value that setup recorded in the file wins. Two things are required: `PRREVIEW_GATE_REPOS`, the list of repos, and the sensitive-data patterns file, which `prreview setup` writes. [docs/configuration.md](docs/configuration.md) lists every setting and its default.

## Repository structure

```text
├── prreview                  # The command line
├── review-loop.sh            # Checks once a minute, starts rounds
├── pr-autoreview.sh          # One round
├── checks/                   # The 13 checklist items
├── lib/                      # Shared bash code
├── tests/                    # Tests
├── scripts/check.sh          # Runs every check, as CI does
├── docs/
│   ├── install.md            #   Install, set up, start, upgrade
│   ├── agent-install.md      #   Install steps for a coding agent
│   ├── configuration.md      #   Every setting, your own checks
│   ├── operations.md         #   A round in detail, failures, removal
│   ├── how-it-reviews.md     #   The checklist, severity, diagrams
│   ├── trust-cost-limits.md  #   Trust, cost, limits
│   ├── github-app.md         #   Post as a GitHub App
│   ├── windows.md            #   WSL2
│   ├── demo.md               #   Demo run and example comment
│   ├── comparison.md         #   Other review tools
│   └── zh-TW/diagrams.md     #   Diagrams for README.zh-TW.md
├── SECURITY.md               # Security model
├── CONTRIBUTING.md           # How to contribute
└── CHANGELOG.md              # Changes per version
```

## Development

```bash
./scripts/check.sh
```

That command runs the lint step, the tests and the check of the docs. It needs no network, no `gh` and no model. Bug reports and small fixes are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) first.

## License

[MIT](LICENSE)
