# Install PR Reviewer with a coding agent

You are installing PR Reviewer for your user. It reviews GitHub pull requests on the user's machine with their Claude Code login, and posts the result as one comment.

- Source: <https://github.com/nagameTW/pr-reviewer>, MIT license.
- Version: `v0.3.0`. Do not install from the default branch.
- It changes only: `~/pr-reviewer`, `~/.local/bin/prreview` and `~/.config/pr-reviewer`. A review also writes to `~/.cache/pr-reviewer` and `~/.local/state/pr-reviewer`.
- Systems: macOS, Linux, and WSL2 on Windows. On WSL2, run every command inside Linux.

## Rules

- Show the user each command that changes the system before you run it.
- Stop and ask before you use credentials, spend money, delete or overwrite data, open network access, use `sudo`, or install something globally.
- Do not run `prreview once`, `prreview run` or `prreview start` until the user says yes. They use the Claude Code usage of the user and post comments as the user.
- Do not ask the user to paste a token or a key into the chat. The user logs in with `gh auth login` and `claude auth login` in their own terminal.
- Keep permission prompts and sandboxing on.
- If a step still fails after one retry, stop. Report the step and the full error text.

## 1. Check the requirements

```bash
for tool in git jq curl openssl flock gh claude; do command -v "$tool" >/dev/null || echo "missing: $tool"; done
command -v timeout >/dev/null || command -v gtimeout >/dev/null || echo "missing: timeout"
command -v sha256sum >/dev/null || command -v gsha256sum >/dev/null || command -v shasum >/dev/null || echo "missing: sha256sum"
gh --version
claude --version
gh auth status
claude auth status
```

Expected: no line starts with `missing:`. `gh` is 2.63.0 or later and `claude` is 2.1.305 or later. `gh auth status` says `Logged in`, and `claude auth status` shows `"loggedIn": true`.

If a tool is missing or too old, show the user the command from [Install the tools](install.md#install-the-tools) and ask before you run it. If a login is missing, ask the user to log in. Do not continue until both logins work.

On macOS, `~/pr-reviewer` is a folder that the background service can read. Do not install into `~/Documents`, `~/Desktop`, `~/Downloads` or iCloud Drive.

## 2. Look for an existing install

```bash
~/pr-reviewer/prreview version
```

- It prints `prreview 0.3.0`: go to step 4.
- It prints another version or an unknown command: follow [Update](#update).
- There is no such file: continue.

## 3. Install

```bash
[ -d ~/pr-reviewer ] || git clone --branch v0.3.0 https://github.com/nagameTW/pr-reviewer.git ~/pr-reviewer
mkdir -p ~/.local/bin
ln -sf ~/pr-reviewer/prreview ~/.local/bin/prreview
```

Expected: exit code 0. Git prints a note about a "detached HEAD", which is normal for a release.

## 4. Configure

Ask the user which repositories to review. Recommend one repository that the user owns. Then run these commands with that name in place of `OWNER/REPO`:

```bash
mkdir -p ~/.config/pr-reviewer
[ -s ~/.config/pr-reviewer/sensitive-patterns ] || (umask 077 && cp ~/pr-reviewer/sensitive-patterns.example ~/.config/pr-reviewer/sensitive-patterns)
~/.local/bin/prreview set PATH "$PATH"
~/.local/bin/prreview repos add OWNER/REPO
```

Expected: the last command prints `Added OWNER/REPO.` or `OWNER/REPO is already on the list.` Repeat it for each repository.

| Name | Value | How to get it |
|---|---|---|
| `repos` | `OWNER/REPO` | The user chooses |
| `PATH` | The `PATH` of this shell | Recorded so that the background service finds `gh` and `claude` |
| `sensitive-patterns` | A file with one regular expression per line | The example file holds common token formats. Tell the user to add the host names and other private names that must not appear in a comment |

Every other setting has a default. [configuration.md](configuration.md) lists them. The user can also run `prreview setup` in a terminal. It asks about each setting, so an agent cannot run it unattended.

## 5. Verify

```bash
~/.local/bin/prreview version
~/.local/bin/prreview status
```

Expected: the first line is `prreview 0.3.0`. The `Repositories:` line names the repositories from step 4.

This check costs nothing and posts nothing.

## 6. Report

Tell the user the version, the files you changed and the output of step 5. If `~/.local/bin` is not on their `PATH`, tell them how to add it. Then tell them what is left for them to decide:

1. `prreview once --pr OWNER/REPO#NUMBER` reviews one PR. It uses their Claude Code usage and posts one comment as their `gh` account.
2. `prreview start` installs the background service. Its first round reviews every open non-draft PR from a trusted author in each listed repository, and comments on each one.

Run either command only after the user says yes to that command.

## Update

Show the user the entry of the new version in [CHANGELOG.md](../CHANGELOG.md) first. Then run:

```bash
cd ~/pr-reviewer
git status --short
git fetch --tags origin
git checkout v0.3.0
```

If `git status --short` prints anything, stop and ask the user. After the update, do steps 4 and 5 again. If the background service is installed, ask the user before you run `prreview restart`. The service keeps the old code until then.

## Uninstall

Ask the user before you run this. It deletes their settings, their checklist and the key of a GitHub App in `~/.config/pr-reviewer`.

```bash
~/pr-reviewer/prreview uninstall
rm -rf ~/.config/pr-reviewer ~/.cache/pr-reviewer ~/.local/state/pr-reviewer
rm -f ~/.local/bin/prreview
rm -rf ~/pr-reviewer
```

[Removing it](operations.md#removing-it) covers custom folders, a GitHub App and other leftovers.
