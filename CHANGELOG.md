# Changelog

All notable changes to this project are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.3.0] - 2026-12-23

If you upgrade from 0.2.2:

- PRs from forks are skipped unless you trust the author. To review all of them
  as before, run `./prreview set PRREVIEW_GATE_FORK_PRS 1` after the upgrade.
- Upgrade by version tag now. See [Upgrading](docs/install.md#upgrading).

### Added

- `prreview once --pr owner/repo#N` reviews one PR now, a fork PR included. It
  exits 0 when the PR has a verdict on its current head, 75 when there is no
  verdict and no failure, and 1 when the PR is not open or cannot be read.
  `PRREVIEW_GATE_ONCE_WAIT` sets how long it waits for a running round (300
  seconds by default).
- `PRREVIEW_GATE_TRUSTED_AUTHORS` lists the logins whose fork PRs are reviewed.
  `PRREVIEW_GATE_FORK_PRS=1` reviews every fork PR.
- `prreview status` shows how many PRs the last round skipped, and the round log
  has a `WARNING:` line with the count.
- `prreview version` and `prreview --version` print the installed release. Every
  command takes `--help` and `-h`.
- `docs/agent-install.md` has the install steps for a coding agent, and
  `AGENTS.md` has the rules for one that changes this repository.
- `README.zh-TW.md` is a translation of the README.
- New pages: `docs/install.md`, `docs/configuration.md`, `docs/operations.md`,
  `docs/how-it-reviews.md`, `docs/trust-cost-limits.md`, `docs/comparison.md`, `docs/github-app.md`,
  `docs/windows.md` and `docs/demo.md`.
- CI runs the tests on macOS with bash 3.2, checks the links in the docs and
  checks the workflow files. `scripts/check.sh` runs the tests and the docs check
  on your machine.

### Changed

- The reviewer reviews a PR only when its branch is in the repository itself, its
  author is on your trusted list, or you name it with `prreview once --pr`. It
  posts nothing on a skipped PR. A fork PR that was open before the upgrade keeps
  its earlier comment, and its new commits are not reviewed. The loop also ignores
  skipped PRs and drafts when it decides whether to start a round.
- `prreview setup` no longer installs the background service unless you answer
  `y`. To install it later, run `prreview start`. The question that switches `gh`
  to `https` is asked only when you install the service.
- After an edit of the title, description or base branch, a PR waits until the
  reviewer's last comment is 10 minutes old. `PRREVIEW_GATE_PR_COOLDOWN_MIN`
  changes the time, and `0` turns the wait off. A push to the PR branch never
  waits. A push to the parent branch of a stacked PR can wait.
- The convention files (such as `CLAUDE.md`, `AGENTS.md`, README and
  CONTRIBUTING) now always come from the newest commit of the default branch. The
  list now includes `CLAUDE.local.md` and `.mcp.json`, and names match in any
  letter case. A stacked PR that changes the README is now reviewed with its diff
  applied. An old branch is reviewed with the rules of today.
- The reviewer finds `gtimeout`, `gsha256sum` and `shasum` on its own. On macOS,
  the coreutils `gnubin` folder no longer has to be on your `PATH`.
- An Approved comment now says "Automated review, not a GitHub approval."
- Two or more findings that do not block and are about tests, conventions,
  wording, process or maintainer docs are folded into one item. The count and the
  verdict do not change.
- The README is shorter. The details moved to `docs/`, and
  `docs/configuration.md` lists every setting.
- `tests/run-all.sh` fails when `shellcheck` is not installed.
- `checks/02-security.md` states CC BY 3.0 for the OWASP Top 10:2025 page. It said
  CC BY-SA 4.0.

### Fixed

- Findings often cited the wrong line, because the model copied the line number of
  the diff file. The model now reads a diff with the source line number on each
  line. In a bench of 404 findings on the old version, about 82 had this error.
- A finding that cites a line past the end of the file keeps its severity and gets
  line 0. The next round can now correct a wrong line of an open finding.
- `prreview uninstall --help` removed the background service, and
  `prreview run --help` started the loop. Commands now reject an argument that they
  do not take, exit with code 2 and change nothing. `prreview set` still accepts any
  value.
- Localization files, such as `locales/en.json` and `.po` files, no longer count
  toward the 40-file limit that triggers a split request. They are still reviewed.
- `prreview setup` stops when `gh` or Claude Code is not logged in and there is no
  terminal. It repeated the question for ever when a pipe answered `y`.
- With `PRREVIEW_GATE_VERIFY_LINES=1`, the line check failed on bash 3.2, which
  macOS ships.
- A comment from another App that repeated the reviewer's hidden marker stopped the
  review of that commit for good. Now the reviewer logs a warning and reviews it.
  After a switch from a GitHub App back to your own account, each head with one App
  comment gets one new review.
- A wrong `PRREVIEW_REVIEW_APP_SLUG` made the reviewer post the same review every
  round. It now stops after two verdicts for one head, until the next push, and the
  log names the setting. This needs a hold directory that can be written. If it
  cannot be written, the PR is skipped and the round fails.
- Error messages are clearer when `gh` is not logged in, when a setting name is
  wrong and when your editor does not start.

### Security

- A fork PR no longer reaches a model by default. Before, anyone who could open a
  PR on a watched repository could start model calls on your account, one for each
  push or edit. The new rule assumes that everyone who can push to the repository
  is trusted.
- The title and body of a linked issue are now scanned against your sensitive
  patterns. Before, that text reached the model without a scan, although the README
  said it was scanned. On a match, or when the scan cannot run, the reviewer posts
  "Review withheld" without the value and does not review the PR. To get a new
  review, edit the issue, then push a commit or edit the PR description.
- With `PRREVIEW_GATE_DISARM_AUTO_MERGE=1`, the reviewer also turns off an
  auto-merge that is armed on a PR it skips because of its author. Before, an
  approval could merge a head that nobody had reviewed. A head that
  `prreview once --pr` reviewed earlier loses its auto-merge too.
- Model text is escaped before it is posted. An `@name` does not notify, a line such
  as `/command` or `bors` does not reach a bot as a command, and text that looks like
  a verdict or a finding is not read as one. Links and images are not changed.
- The token of a GitHub App now covers only the repository of the PR. Before, it
  covered every repository of the installation.
- `SECURITY.md` lists the smallest token scope for each setting, and says that only
  the latest release gets fixes.

## [0.2.2] - 2026-10-22

### Security

- A failed or partial `cat` while the reviewer built a slice could drop the
  hunks of one file. A large diff is split into slices, and each slice is
  built by joining part files. If `cat` failed to read or write one part,
  for example because the disk was full, the slice was shorter but not
  empty. The reviewer then reviewed a slice that lacked a file and gave a
  verdict on the whole diff. This needs a failed read or write of a scratch
  file. Now the reviewer keeps a slice only when every part is joined. If
  one slice is lost, it reviews the whole diff in one pass.
- A failed `jq` call could turn `request_changes` into `approve`. The
  reviewer counts blocking findings with `jq` before the citation check,
  before the line check and before the verdict rule. If one of those calls
  failed, the count was empty, and the shell reads an empty count as 0. A
  blocker that was dropped or not counted was then not seen, and a review
  with a blocker could be approved. This needs a `jq` failure at one of
  those steps. Now an empty count before the citation check counts as a
  dropped blocker. An empty count before the line check skips that check.
  An empty count in the final tally skips the PR and posts no review.
- A failed digest step could give a review key that matched earlier
  markers. The key is the head SHA, a dash and a 12-digit digest of the
  title, description and base branch. If `jq`, `sha256sum` or `cut` failed
  in the digest step, the key was the head SHA and a dash with no digest.
  The handled check matches the key as a fixed string, so it matched every
  marker posted for that head. The reviewer could then skip a PR whose
  title or description had changed. This needs a tool failure in the digest
  step. Now the reviewer prints no key unless the digest is 12 hex digits,
  and it skips the PR when there is no key.
- A slice plan or a part list that was cut short could drop part of a large
  diff from the review. The reviewer packs the parts of a large diff into
  slices, and it builds each slice from the part files its plan names. It
  did not check whether the packing step had failed. A packer that printed
  the first rows of the plan and then failed gave fewer slices, and those
  slices agreed with each other, so the count check passed. A part selector
  that printed some rows and then failed dropped a part in the same way. The
  reviewer then gave a verdict on the whole diff after it had read a part of
  it. This needs a failure of the packing step or of the awk call that
  selects the parts of a slice. Now the reviewer checks the status of both.
  It also checks that the plan holds every part of the diff once, in order.
  On any failure it reviews the whole diff in one pass.
- A review key without its head SHA could mark a later head as handled. The
  key is the head SHA, a dash and a 12-digit digest. A separate `jq` call
  reads the head SHA. If that call failed, the key was a dash and the
  digest. If the PR had no head field, the key began with the text `null`.
  The handled check does not match such a key against the marker of a head
  that has its SHA. It does match a marker the reviewer posted under the
  same fault, and a later head with the same title, description and base
  branch was then not reviewed. This needs a failed or empty read of the head
  in two rounds. Now the reviewer prints no key unless the head is 40
  lowercase hex digits, and it skips the PR when there is no key.

## [0.2.1] - 2026-10-21

### Changed

- gh 2.63.0 or later is now required. The reviewer reads `baseRefOid` with
  `gh pr view --json`, and gh 2.63.0 is the first release that lists it. The
  reviewer and `prreview setup` check `gh --version` and refuse an older gh
  with a message that names both versions.
- Alert issues in `PRREVIEW_ALERT_REPO`, and their "Still failing" comments,
  now record the time in UTC.
- The README and SECURITY.md state the limits of their claims more precisely,
  and the README warns that the first run reviews every open non-draft PR.
- The reviewer requires Claude Code 2.1.305 or later. It checks
  `claude --version` at startup and does not run on an older version, and
  `prreview setup` checks it too. Before 2.1.295, `--tools` did not apply to
  tools that register after launch, and 2.1.304 fails every request on
  Vertex, Bedrock and gateways with this tool set. To upgrade, see Upgrading
  in the README.
- A round now skips a PR, and tries it again next round, when its merge base
  cannot be found, when its diff cannot be fetched, or when the diff is
  incomplete. v0.2.0 reviewed the PR without applying the diff to the tree
  when the merge base was missing.
- After the upgrade, each open PR based on another branch gets one more
  review, because its review key now holds the base commit. A PR into the
  default branch keeps its key and is not reviewed again.

### Fixed

- Findings now cite the line in the changed file, not a line of the diff. The
  review, red-team and output-repair prompts never said which line number the
  `line` field means. In an end-to-end check, a model that had Read the diff
  file cited that file's line numbers, for example `db.py:35` where the code
  was at line 43. The prompts now say it: the line number on the new side of
  the cited file, counted from the hunk header. A number that Read shows is
  used only when the file on disk is the version after the change. That is
  not so when the diff did not apply, or for a convention file the reviewer
  restored. For a deleted line the model uses the nearest line that still
  exists, and for a deleted file it uses 0.
- The red-team and refutation prompts now describe the review tree with the
  same text as the main review. Each used to choose its own text from one
  fact, whether the diff applied. For a PR based on another branch, the tree
  is that branch, and those texts were then wrong whether or not the diff
  applied. Both now also get the note about convention files the reviewer
  restored.
- A PR that changes no files is skipped with a log line that says so. v0.2.0
  skipped it too. The new diff fetch for the exact head commit read the empty
  diff of such a PR as a diff it could not read.
- The review prompt now says how a PR based on another branch gets its
  convention files. The reviewer replaces each convention file that the tree
  already tracks with the version on the newest commit of the default branch.
  It removes a file that the default branch does not have. It does not add a
  file that only the default branch has. The prompt said that every
  convention file came from the default branch. The reviewer now skips the PR,
  and tries it again next round, when a replacement step fails: the file
  list, the read of the file list of the default branch, the checkout of a
  file, the removal of a file from the index, or the removal of a file from
  the review tree. A failed read of the default branch no longer counts as a
  file that the default branch does not have, so it removes no file. Before,
  such a failure went unnoticed and the review went on.
- The round task for round 2 and later now names the exception to its delta
  limit. A file with a prior line "N more finding(s) on this file" is
  searched in full, also when the delta does not touch it. The task said both
  that such a file is not searched and that it is searched in full.
- The reviewer no longer skips every stacked PR on a host without GNU grep,
  such as macOS with its default tools. The step that replaces convention
  files looked a path up with `grep -z`, which only GNU grep has. It now
  compares the paths in Bash 3.2 itself. A file name with a newline is now
  compared as a whole, and a file list that ends in the middle of a name
  skips the PR.

### Security

- The reviewer now sets the model's tools explicitly. Every review,
  refutation and red-team call gets `--tools "Read,Grep,Glob"`, and the
  output-repair call gets no tool. v0.2.0 set only path rules on top of
  Claude Code's defaults, so `Bash` was in the tool set. In a check on
  Claude Code 2.1.305, the shell commands `ls`, `cat`, `git log` and
  `git show` ran inside the review clone without a rule, and shell commands
  that named a path outside the clone were refused.
- Every call also turns off MCP servers (`--strict-mcp-config`,
  `--disallowedTools "mcp__*"`, `ENABLE_CLAUDEAI_MCP_SERVERS=false`), skills
  and slash commands (`--disable-slash-commands`) and auto memory
  (`CLAUDE_CODE_DISABLE_AUTO_MEMORY=1`).
- Every call also gets `--restricted`, so Claude Code itself confines the
  file tools to the review clone and to private directories for that call.
  Each directory holds only the call's diff or slice, or the PR's title and
  description, so no call can read another pull request's scratch files or
  another slice's scratch diff. A slice review can still read every source
  file in the review clone.
- Every prompt now goes to Claude Code on stdin. Before, the refutation,
  red-team and repair prompts were on the command line, where other users of
  the same machine could read them in the process list. Those prompts quote
  finding text and code from the pull request.
- As defense in depth, the `claude` process starts with `GH_TOKEN`,
  `GITHUB_TOKEN`, `GH_ENTERPRISE_TOKEN` and `GITHUB_ENTERPRISE_TOKEN` empty.
- The reviewed diff is now fetched for the exact head commit the verdict
  names. Before, the diff, the list of changed files and the head SHA in the
  verdict marker were read in separate calls. If the author force-pushed
  during a round, the verdict and its marker could name a head the model never
  reviewed. The file list now comes from the same diff, and a diff with a
  different number of files than GitHub reports for the PR is not reviewed.
- The merge base now comes from the two commit IDs in one read of the PR: its
  base commit and its head commit. Before, it came from the base branch name
  in a later call, so a push to the base branch between the two calls could
  change the comparison. A PR based on another branch is now reviewed again
  when its parent branch moves, because its review key now holds the base
  commit. SECURITY.md lists the limit that stays for a PR into the default
  branch.

## [0.2.0] - 2026-10-12

### Added

- First public version. `pr-autoreview.sh` reviews every new head of every
  open pull request in the repos listed in `PRREVIEW_GATE_REPOS` with headless
  Claude Code, and posts one comment per head. It never approves or merges,
  and it leaves auto-merge alone unless `PRREVIEW_GATE_DISARM_AUTO_MERGE=1`.
- `review-loop.sh` runs a round once a minute while any listed repo has an
  open pull request.
- `sensitive-patterns.example`, a starting list of secret patterns for the
  required sensitive-data scan.
- `prreview`, the setup and control command. `prreview setup` walks through
  the tools, the GitHub login, the repositories, how many PRs to review at
  once, the model, the sensitive-data patterns and the checklist, then
  installs the loop as a launchd agent (macOS) or a systemd user service
  (Linux, WSL2). `prreview repos`, `prreview set`, `prreview checks`,
  `prreview status` and `prreview logs` cover day-to-day changes.
- Posting as a GitHub App. `prreview setup` links to a pre-filled App
  registration page, stores the App's key privately, and checks the App can
  see every listed repository; comments then come from `<app-name>[bot]`. Set
  with `PRREVIEW_REVIEW_APP_ID` and `PRREVIEW_REVIEW_APP_KEY`; the App's name
  is read from GitHub every round.
- `checks/`, the review checklist as one Markdown file per item. Add a file
  to add an item, delete one to drop it; `applies_to` front matter limits an
  item to PRs that change matching files.
- The README documents these settings: `PRREVIEW_GATE_HOLDOFF_DIR`,
  `PRREVIEW_GATE_REDTEAM_SPEC_MAX`, `PRREVIEW_GATE_LOCK`,
  `PRREVIEW_STATE_DIR` and `PRREVIEW_GATE_CURSOR`.
- The default models are `claude-opus-5-5` for the review, the refutation
  pass and the red team, and `claude-sonnet-5-5` for repairing unparseable
  output. `PRREVIEW_REVIEW_MODEL` and `PRREVIEW_GATE_CHEAP_MODEL` set other
  models.
- The review rules in `checks/02b`, `03` and `10`, and the first rule in
  `checks/02`, cite the OWASP, CWE, RFC and MCP texts.
- `checks/09` covers a change to a heuristic, a limit, a model choice or a
  prompt.
- `checks/03` accepts as placeholders the ranges and names reserved for
  documentation: RFC 5737 and RFC 3849 addresses, RFC 9542 MAC addresses,
  and the RFC 2606 and RFC 6761 domains. A host address from the RFC 1918
  private ranges is a finding, except in code that handles private addresses
  and its tests.
- The severity calibration in the review prompt sets the HIGH case to a
  realistic input that gets a wrong result, or valid input that is rejected.
  When HIGH or MEDIUM is unclear, wrong output goes to HIGH.
- A finding that a round carries into the next round is copied verbatim.
- A doc finding on a `README` or `CONTRIBUTING` file, an `.env.example` file
  or a file under `docs/` always counts as one that everyone reads, not only
  maintainers. A doc finding on any other file keeps the reader the model
  gave it.

[Unreleased]: https://github.com/nagameTW/pr-reviewer/compare/v0.3.0...HEAD
[0.3.0]: https://github.com/nagameTW/pr-reviewer/releases/tag/v0.3.0
[0.2.2]: https://github.com/nagameTW/pr-reviewer/releases/tag/v0.2.2
[0.2.1]: https://github.com/nagameTW/pr-reviewer/releases/tag/v0.2.1
[0.2.0]: https://github.com/nagameTW/pr-reviewer/releases/tag/v0.2.0
