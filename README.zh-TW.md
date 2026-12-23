<div align="center">
  <h1>PR Reviewer</h1>
  <p>
    <a href="https://github.com/nagameTW/pr-reviewer/actions/workflows/ci.yml"><img src="https://github.com/nagameTW/pr-reviewer/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
    <a href="./LICENSE"><img src="https://img.shields.io/github/license/nagameTW/pr-reviewer?style=flat-square&logo=opensourceinitiative&logoColor=white&color=3DA639" alt="License"></a>
    <a href="#需求"><img src="https://img.shields.io/badge/bash-3.2%2B-4EAA25" alt="bash 3.2+"></a>
  </p>
  <p><a href="README.md">English</a> | <a href="README.zh-TW.md">繁體中文</a></p>
</div>

本文件譯自英文版，內容以英文版為準。

pr-reviewer 在使用者自己的機器上，以本人的 Claude Code 登入審查 GitHub PR，並把結果貼成一則留言。不需要 GitHub Action 與 webhook，也不需要 repo 的管理員權限。

<p align="center">
  <img src="docs/images/demo.gif" alt="終端機與 PR 頁面的錄影。prreview once 審查一個測試 PR 並貼出留言，結果是 Changes requested，列出三個擋下核准的問題，其中一個是 CRITICAL 的 SQL injection。推送兩次修正後，最後一則留言顯示 Approved。" width="600">
</p>

pr-reviewer 監看使用者列出的 repo。一輪指一次完整的處理：挑出要審查的 PR，並貼出留言。一輪之中，pr-reviewer 檢查[受信任作者](docs/operations.md#whose-prs-it-reviews)開啟的 PR。PR 每出現新的 head（最新的 commit），就以無介面模式呼叫 [Claude Code](https://code.claude.com/docs/en/overview) 執行審查。審查完成後，pr-reviewer 貼出一則留言，內含審查結果（核准或要求修改）與問題清單。

留言以使用者自己的 `gh` 帳號發出。若要改用獨立的機器人名稱，可以設定 [GitHub App](docs/github-app.md)，也就是 GitHub 提供給程式使用的帳號。[展示頁](docs/demo.md)說明錄影中的執行過程，並附一則完整的留言。

## 安全與成本

完整說明見 [SECURITY.md](SECURITY.md) 與 [docs/trust-cost-limits.md](docs/trust-cost-limits.md)。

- 只留言。pr-reviewer 不核准 PR，也不合併 PR。
- 模型只能讀取。他只能在每個 PR 專屬的獨立工作目錄（git worktree）中使用 `Read`、`Grep` 與 `Glob`。PR 的程式碼不會執行。
- 請在只有使用者本人使用的機器上執行。服務使用使用者的 `gh` 登入與 Claude Code 登入。
- 受審查 PR 的程式碼會經由 Claude Code 傳送到 Anthropic。
- 寫入的位置是 `~/pr-reviewer`、`~/.local/bin/prreview`，以及 `~/.config`、`~/.cache` 與 `~/.local/state` 內的 `pr-reviewer` 資料夾。`prreview start` 另外為目前的使用者新增背景服務。[移除方式](docs/operations.md#removing-it)。
- 預設略過來自 fork、且作者不在受信任名單的 PR。`prreview once --pr` 會審查使用者指定的任何 PR，[設定](#設定) `PRREVIEW_GATE_FORK_PRS=1` 則審查所有 fork PR（[完整規則](docs/trust-cost-limits.md#trust)）。
- pr-reviewer 使用使用者的 Claude Code 登入，因此審查計入使用者的用量上限。審查展示用的 PR，第一輪花費 $0.54，三輪共花費 $1.14。

## 狀態與限制

- 1.0 之前。版本之間任何內容都可能改變。升級前請閱讀 [CHANGELOG.md](CHANGELOG.md)。
- 尚無人統計 pr-reviewer 找出多少 bug，也尚無人統計誤報的數量。
- 只支援 GitHub。可在 macOS、Linux 與 WSL2 上執行。CI 不測試 WSL2。
- 下列情況適合改用其他工具：需要能擋下合併的必要檢查、多人共用一個 Claude 登入，或程式碼不可傳送到 Anthropic。各工具的比較見 [docs/comparison.md](docs/comparison.md)。

## 需求

- macOS 或 Linux。在 Windows 上，於 WSL2 內執行。
- bash 3.2 以上。macOS 內建的 `/bin/bash` 可用。
- [gh](https://cli.github.com/) 2.63.0 以上與 [Claude Code](https://code.claude.com/docs/en/overview) 2.1.305 以上。兩者都須已登入。
- `git`、`jq`、`curl`、`openssl` 與 `flock`。另需一個 timeout 指令（`timeout` 或 `gtimeout`），以及一個 SHA-256 指令（`sha256sum`、`gsha256sum` 或 `shasum`）。
- Linux 上需 systemd 240 以上，供背景服務使用。

`prreview setup` 檢查每一項，並印出適合該系統的安裝指令。詳見[安裝工具](docs/install.md#install-the-tools)。

## 快速開始

使用 coding agent 安裝時，把 [docs/agent-install.md](docs/agent-install.md) 交給他。

**1. 取得程式碼，並把 `prreview` 放進 `PATH`**（[細節](docs/install.md#1-get-the-code)）。

```bash
git clone --branch v0.3.0 https://github.com/nagameTW/pr-reviewer.git ~/pr-reviewer
```

Git 會印出「detached HEAD」的說明，這是下載指定版本時的正常訊息。接著建立指令連結，此步驟可以重複執行：

```bash
mkdir -p ~/.local/bin && ln -sf ~/pr-reviewer/prreview ~/.local/bin/prreview
```

確認安裝成功：

```bash
prreview version
```

預期輸出：

```text
prreview 0.3.0
```

若出現 `command not found: prreview` 或 `prreview: command not found`，執行下一個指令，把 `~/.local/bin` 加入 `PATH`，再開啟新的終端機。使用 bash 時，把 `~/.zshrc` 改成 `~/.bashrc`。

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc
```

在 macOS 上，不要把 clone 放在 `~/Documents`、`~/Desktop`、`~/Downloads` 或 iCloud Drive，背景服務無法讀取這些資料夾。

**2. 執行 setup**。每次只問一個問題，按 Enter 沿用括號內的值。至少列入一個自己擁有的 repo。在 **Background service** 一項回答 `n`。

```bash
prreview setup
```

**3. 對已列出 repo 中的一個測試 PR 執行審查**。把 `you/repo#12` 換成該 PR。此步驟發出真實的模型呼叫，並以 `gh` 帳號貼出留言。執行成功時，終端機先印出留言的連結，再印出 `ROUND USAGE` 與花費。

```bash
prreview once --pr you/repo#12
```

**4. 啟動服務。**

> [!WARNING]
> 注意：在信任 pr-reviewer 之前，只列出自己擁有的 repo。第一輪會審查所列 repo 中，每個作者受信任、狀態為開啟的非草稿 PR，並以 `gh` 帳號在每個 PR 上留言。每次審查都消耗模型用量。

```bash
prreview start
```

`prreview status` 顯示狀態，`prreview logs -f` 持續追蹤日誌（[細節](docs/install.md#4-start-the-service)）。

## 常用指令

| 指令 | 用途 |
| --- | --- |
| `prreview repos add owner/repo`、`prreview repos remove owner/repo` | 變更受審查的 repo |
| `prreview set <name> <value>`、`prreview get <name>`、`prreview unset <name>` | 變更、讀取或重設設定 |
| `prreview once`、`prreview run` | 在此終端機執行一輪，或持續執行每一輪 |
| `prreview once --pr owner/repo#12` | 立即審查該 PR，fork PR 也包含在內 |
| `prreview stop`、`prreview start`、`prreview restart` | 控制背景服務 |
| `prreview status`、`prreview logs -f` | 顯示狀態與略過的 PR，並持續追蹤日誌 |
| `prreview checks` | 列出、新增或移除審查項目 |
| `prreview uninstall` | 移除背景服務，設定保留 |
| `prreview version` | 顯示版本 |
| `prreview <command> --help` | 顯示該指令的用法 |

完整移除的方式見[移除說明](docs/operations.md#removing-it)。

## 升級

把 `vX.Y.Z` 換成 [releases 頁面](https://github.com/nagameTW/pr-reviewer/releases)列出的版本。

```bash
cd ~/pr-reviewer
git fetch --tags origin
git checkout vX.Y.Z
./prreview setup
```

所有問題都按 Enter，即可保留原本的答案。各版本之間的變更見[升級說明](docs/install.md#upgrading)。

## 審查運作方式

pr-reviewer 依一份 13 個項目的檢查清單審查 diff。每個項目是 `checks/` 內的一個檔案。

| 項目 | 檢查內容 |
| --- | --- |
| 1 正確性 | 程式錯誤、未處理的輸入、改動後會失效的呼叫端、並行的問題 |
| 2 安全性 | 注入攻擊、授權缺口、加密與機密處理、資料暴露 |
| 2b AI agent 安全 | Prompt injection、未經檢查就使用的模型輸出、讓 LLM 能做超出需要的操作 |
| 3 敏感資料 | 真實位址、主機名稱、token 或憑證 |
| 4 專案限制 | repo 自己寫下的規則 |
| 5 測試 | 讓 CI 變弱的改動、修正 bug 卻未加測試、斷言過弱 |
| 6 設計 | 過度設計、改動放錯位置 |
| 7 文件同步 | 仍在描述舊行為的文件 |
| 8 相依套件 | 未宣告的相依套件，或鎖定版本的方式與其他套件不一致 |
| 9 證據優先 | 沒有實測數據，就改動依經驗設定的規則、數值上限、所用的模型或 prompt |
| 10 工具範圍 | 模型可呼叫的工具範圍過廣，或使用時無需核准 |
| 11 需求是否達成 | diff 未達成關聯 issue 的某項需求 |
| 12 漏修同類問題 | 修了其中一處，相鄰且寫法相同的程式碼仍有同樣的缺陷 |

每個問題有嚴重度，由高到低是 CRITICAL、HIGH、MEDIUM、LOW。CRITICAL 與 HIGH 的問題會擋下核准，審查結果為 Changes requested（要求修改）。MEDIUM 與 LOW 的問題只列出，不改變審查結果。審查結果是留言中的文字，不是 GitHub 內建 review 功能的核准或要求修改。[docs/how-it-reviews.md](docs/how-it-reviews.md) 說明檢查清單、一輪的每個步驟，以及 pr-reviewer 不回報的內容。使用者可以[新增、移除或修改項目](docs/configuration.md#adding-your-own-checks)。四張圖收在[圖表頁](docs/zh-TW/diagrams.md)。

## 設定

`prreview setup` 把設定寫到 `~/.config/pr-reviewer/config`。同名的環境變數（在 shell 中設定的值）優先於設定檔，`PATH` 除外：`PATH` 以 setup 記錄在設定檔內的值為準。必填的有兩項：`PRREVIEW_GATE_REPOS`（repo 清單），以及敏感資料的 patterns 檔，由 `prreview setup` 寫入。[docs/configuration.md](docs/configuration.md) 列出每項設定及其預設值。

## 專案結構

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

`docs/` 內除 `zh-TW/diagrams.md` 之外，各頁只有英文版。

## 開發

```bash
./scripts/check.sh
```

該指令執行 lint、測試與文件檢查，不需要網路、`gh` 或模型。歡迎回報 bug 與提交小型修正，送出前先讀 [CONTRIBUTING.md](CONTRIBUTING.md)。

## 授權

[MIT](LICENSE)
