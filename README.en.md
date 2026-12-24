# Railway CLI One-Click Kit (Railway 원클릭 키트)

[한국어](README.md) | **English**

A kit for Windows that lets you install **Railway CLI** (the tool that puts your app on the internet), sign in, deploy and remove it with **a few button clicks**. You do not need to memorise commands.

![Home screen of the dashboard window: four status cards for install, sign-in, app folder and project link, and a deploy button](docs/images/dashboard-home.png)

*The screen was made with sample data. The text inside the window is in Korean.*

---

## Contents

- [1. About this project](#1-about-this-project)
- [2. Main features](#2-main-features)
- [3. Quick start](#3-quick-start)
- [4. Requirements and programs](#4-requirements-and-programs)
- [5. How to download](#5-how-to-download)
- [6. How to install](#6-how-to-install)
- [7. How to run](#7-how-to-run)
- [8. Settings](#8-settings)
- [9. How to use](#9-how-to-use)
- [10. Workflow](#10-workflow)
- [11. How it works](#11-how-it-works)
- [12. Architecture](#12-architecture)
- [13. Security and data flow](#13-security-and-data-flow)
- [14. Commands](#14-commands)
- [15. Test build deploy](#15-test-build-deploy)
- [16. Updating and change history](#16-updating-and-change-history)
- [17. Files and documents](#17-files-and-documents)
- [18. Troubleshooting](#18-troubleshooting)
- [19. FAQ](#19-faq)
- [20. Legal copyright license commercial use](#20-legal-copyright-license-commercial-use)

---

## 1. About this project

| Term | Plain meaning |
|---|---|
| **Railway** | A paid and free service that runs your app, server or database on the internet |
| **Railway CLI** | The official program for using Railway by typing commands |
| **This kit** | A window and menus that run those commands for you. You use it by double-clicking a `.bat` file |
| **Deploy** | Upload the files of your app from your PC to Railway and run them |

- **Who it is for:** people new to typing commands who want to use Railway on Windows.
- **What it does not do:** it does not create your Railway account, pay your bills or change your app code.
- This kit is an **independent tool, not connected** to Railway Corp.

## 2. Main features

| Feature | Description |
|---|---|
| Dashboard window | Double-click a `.bat` and a window opens with one **지금 할 일** (next step) button |
| Install and update | Installs with npm; without Node.js it downloads the file from GitHub Releases |
| Sign-in | You approve it in your browser |
| Deploy | Uploads **only the app folder you chose**. Dangerous folders (a whole drive, your whole user folder and so on) are refused |
| Logs and public address | Run logs, build logs, view and create public addresses |
| 30 functions | The other Railway commands run in a black console window from the **기능** (Features) screen |
| Self-check | Checks Node.js, CLI, sign-in and internet in one go (console menu) |
| Removal | Removes the CLI and sign-in data. Your code and your apps on Railway stay |

## 3. Quick start

You need three things: a **Windows PC, internet and a Railway account**.

1. [Download the ZIP](https://github.com/sodam-ai/Railway-CLI_One-Click_Kit/archive/refs/heads/main.zip) → [unblock it](#5-how-to-download) before extracting → extract
2. Double-click **`시작하기.bat`** ("Start here") → a window opens. If the CLI is missing, **installation starts right away**.
3. When the browser opens, sign in to Railway and approve.
4. Follow the big button in the window: **choose app folder → deploy**.

**Expected result:** the window shows "올렸어요" (uploaded). To show the app to others, create an address in the **공개 주소** (Public address) menu.

## 4. Requirements and programs

### Required

| Item | Condition | Where to get it |
|---|---|---|
| Operating system | Windows 10 (version 1803 or later) or 11, 64-bit (x64) | Check in Settings → System → About |
| Windows PowerShell 5.1 | Included in Windows | Nothing to install |
| Internet | Needed to install, sign in and deploy | |
| Railway account | Free sign-up available | https://railway.com |

> ARM64 and 32-bit Windows were not tested.

### Optional

| Program | With it | Without it | Where to get it |
|---|---|---|---|
| **Node.js** 16 or later (latest LTS advised) | Installed with npm (smoothest) | The program file is downloaded from GitHub | https://nodejs.org/en/download |
| **Microsoft Edge** or **Google Chrome** | The dashboard window opens | The console menus are used | Edge: https://www.microsoft.com/edge · Chrome: https://www.google.com/chrome/ |
| **Git** | You can get the repository with `git clone` | Use the ZIP | https://git-scm.com/download/win |

**Administrator rights are not needed.** Everything is installed inside your own user folder and the kit shows no administrator (UAC) prompt.

### Costs

The kit is free. **Railway service fees are separate.** The table below was checked on the official pages on 2026-12-25 and can change, so see https://railway.com/pricing.

| Plan | Monthly price | Included usage | Card needed |
|---|---|---|---|
| Free Trial | $0 | $5 given once, 30 days | No |
| Free | $0 | $5 each month (does not roll over) | No |
| Hobby | $5 | $5 each month | Yes |
| Pro | $20 per workspace | $20 each month | Yes |

- When the trial ends (30 days) or the $5 is used up, **your services stop.** Pick Free or Hobby, then deploy again.
- If you do not connect a GitHub account or your account cannot be verified, you may get a **limited trial** with restricted outbound network access. See the [official page](https://docs.railway.com/reference/pricing/free-trial).

## 5. How to download

### Way A: ZIP (recommended)

1. Open https://github.com/sodam-ai/Railway-CLI_One-Click_Kit.
2. Press the green **Code** button → **Download ZIP**.
3. **Before extracting**, right-click the ZIP → **Properties** → tick **Unblock** near the bottom → **OK**. (If there is no tick box, just continue.)
4. Right-click the ZIP → **Extract All**.

**Expected result:** the folder contains `시작하기.bat`, `INSTALL.bat`, `RUN.bat` and `UNINSTALL.bat`.

### Way B: Git (developers)

In Command Prompt, go to the folder where you want the kit and run:

```bat
git clone https://github.com/sodam-ai/Railway-CLI_One-Click_Kit.git
```

> **Keep the kit folder outside your app folder.** The kit refuses to deploy a folder that contains itself.

## 6. How to install

1. Double-click **`시작하기.bat`** in the kit folder.
   - If a blue **"Windows protected your PC"** box appears, press **More info → Run anyway**.
2. A window opens and, if the CLI is missing, **installation starts by itself**. Leave the window open and wait.
3. You are done when the window shows **"설치돼 있어요 (v…)"** (installed). If you are not signed in, sign-in starts next.

### What installation does

| Step | Action |
|---|---|
| 1 | Checks for Node.js, npm and PowerShell |
| 2 | With npm: `npm install -g @railway/cli` |
| 3 | Without npm, or if it fails: downloads the Windows program from GitHub Releases into `%LOCALAPPDATA%\Programs\Railway` |
| 4 | Adds that folder to **your user PATH** (the list of places commands are searched). The old value is backed up |
| 5 | Checks with `railway --version` |

The install record is in `%TEMP%\railway_install.log`.

**If it fails:** see [18. Troubleshooting](#18-troubleshooting).

## 7. How to run

| File | First screen in the window |
|---|---|
| **`시작하기.bat`** (start here) | Home: four status cards and the next-step button |
| `INSTALL.bat` | Install and update screen. Installs if missing, otherwise checks for a newer version right away |
| `RUN.bat` | Features screen: 30 buttons |
| `UNINSTALL.bat` | Removal screen |

- The window opens as an **app window** of Edge or Chrome. If it does not appear within about 30 seconds, a console window is used instead.
- To use the console from the start: type `cmd` in the address bar of the kit folder → Enter → run:

```bat
시작하기.bat --classic
```

## 8. Settings

### My app folder

Press **앱 폴더 고르기** (Choose app folder) on the home screen and pick the folder that holds your app. It is remembered.

| Folders you cannot choose | Why |
|---|---|
| Top of a drive (`C:\` and so on) or of a network share | The whole disk would be uploaded |
| Your user folder and the folders above it | All your files would be uploaded |
| The Desktop, Documents, Downloads, Pictures, Music, Videos or OneDrive folder **itself** | Personal files would be uploaded (an app folder inside them is fine) |
| Windows, Program Files, ProgramData, `AppData`, `.ssh`, `.railway` | System files or sign-in data would be uploaded |
| The kit folder, folders inside it, folders that contain it | The kit would be uploaded with the app |

> **Caution:** "linked folders" (junctions, symlinks) that point somewhere else can pass this check. Look at the **folder to be uploaded** shown above the button.

### Sign-in and project

- **Sign-in:** the sign-in button in the window → approve in the browser. If no browser can open, use **2 Login (browserless)** in the 30-function console menu.
- **Workspace:** if you have several, the window asks you to pick one when creating a new project.
- **Connect an existing project:** **이미 있는 프로젝트에 연결** (Connect to an existing project) on the deploy screen → choose with arrow keys and Enter in the console.

### Environment variables

**The kit needs no environment variables.**

Settings your app needs (database address, API keys and so on) are entered on your project page on the Railway site, or viewed with console menu **24**.

These optional values are read by **Railway CLI** (checked in the CLI 5.91.2 source).

| Name | Effect |
|---|---|
| `RAILWAY_TOKEN` | Sign in with a project token (for automation). When set, the CLI uses it instead of your login |
| `RAILWAY_API_TOKEN` | Sign in with an account or workspace token |
| `RAILWAY_NO_TELEMETRY=1` or `DO_NOT_TRACK=1` | Turn off the usage statistics of the CLI |
| `RAILWAY_NO_AUTO_UPDATE=1` | Turn off the automatic update of the CLI |

Example: turn off statistics (run once in Command Prompt, then open a new window)

```bat
setx RAILWAY_NO_TELEMETRY 1
```

> A token is as secret as a password. Do not leave it in files, screenshots or chats.

## 9. How to use

The menu at the top of the window:

| Menu | What it does |
|---|---|
| 홈 (Home) | Four status cards and the next step |
| 설치·업데이트 (Install and update) | Install or check for a newer version |
| 배포 (Deploy) | Deploy now, create a new project and deploy, redeploy, change app folder |
| 로그 (Logs) | Run log and build log (last 200 lines) |
| 공개 주소 (Public address) | List and create addresses |
| 기능 (Features) | 30 functions (a console opens at that function) |
| 제거 (Remove) | Remove |
| 도움말 (Help) | Open the guide, your app folder or the Railway site |

### Your first deployment

1. On **Home**, press the big button step by step: install → sign in → choose app folder → deploy.
2. Check the **folder to be uploaded** above the deploy button.
3. With no linked project press **새 프로젝트를 만들어 배포** (Create a new project and deploy); otherwise **배포하기** (Deploy).
4. The progress record scrolls below. At the end you see "올렸어요" (uploaded) or "배포에 실패했어요" (deploy failed).

### Uploading again

- After changing your app files → **배포 → 지금 배포** (Deploy → Deploy now). The new files in your folder are uploaded.
- **다시 배포** (Redeploy) runs the latest deployment already on Railway again. It does not ask first.

### Showing it to others

**공개 주소 → 공개 주소 만들기** (Public address → Create). **Anyone can open** the address.

### The 30 functions

![Features screen with 30 numbered buttons such as sign-in, deploy, logs and variables](docs/images/dashboard-features.png)

### Removing

![Removal screen listing what is deleted and what stays, with remove and cancel buttons](docs/images/dashboard-uninstall.png)

On the **제거** (Remove) screen press **제거하기 → 제거**.

| Removed | Kept |
|---|---|
| Railway CLI (npm, scoop, cargo, direct install) | Your app code |
| Sign-in data and folder links (`.railway` and so on) | Node.js |
| The app folder location remembered by the kit | Your apps on Railway |
| The PATH entry of the direct install folder | This kit folder |

> Apps on Railway keep running and **may keep costing money.** To finish completely, delete the service or project on the Railway site.

## 10. Workflow

**The order from first start to deployment.** The next-step button in the window follows it.

```mermaid
%%{init: {"htmlLabels": false}}%%
flowchart TD
    A["Double-click 시작하기.bat"] --> B{"Railway CLI installed?"}
    B -->|"No"| C["Install"]
    B -->|"Yes"| D{"Signed in?"}
    C --> D
    D -->|"No"| E["Approve sign-in in the browser"]
    D -->|"Yes"| F{"App folder chosen?"}
    E --> F
    F -->|"No"| G["Choose app folder"]
    F -->|"Yes"| H{"Project linked?"}
    G --> H
    H -->|"None"| I["Create a new project and deploy"]
    H -->|"Linked"| J["Deploy"]
    I --> K["Check logs and create a public address"]
    J --> K
```

The same in words:

| State | Text on the button |
|---|---|
| No CLI | 설치하기 (Install) |
| Not signed in | 로그인 (Sign in) |
| No app folder | 앱 폴더 고르기 (Choose app folder) |
| No linked project | 새 프로젝트를 만들어 배포 (Create and deploy) |
| Everything ready | 배포하기 (Deploy) |
| Sign-in or link state unknown | 다시 확인 (Check again); deployment is blocked for now |

> If the diagram shows as code text: open this file on the GitHub website or in a Markdown viewer that supports Mermaid. The table above has the same content.

## 11. How it works

1. The `.bat` file runs the PowerShell script `lib\dashboard\launch.ps1`. The execution-policy bypass (`-ExecutionPolicy Bypass`) applies **to that one run only** and does not change your PC settings.
2. `launch.ps1` starts a hidden **window server** (`server.ps1`). It accepts connections **only from your own PC** (`127.0.0.1`).
3. The server opens Edge or Chrome as an app window and shows `index.html`.
4. When you press a button the screen sends only a **fixed action name**, and the server runs the matching `railway` command.
5. Close the window and the server stops by itself after a few seconds. While a task is running it stays until the task ends.
6. If the window cannot be used, the same functions are in the console menus (`lib\start.ps1`, `RUN.bat`).

## 12. Architecture

**Which file calls what.** The upper box is your computer and the lower box is the internet.

```mermaid
%%{init: {"htmlLabels": false}}%%
flowchart TD
    subgraph PC["My computer"]
        BAT["4 bat files"]
        LAUNCH["Open window<br/>launch.ps1"]
        SERVER["Window server<br/>server.ps1"]
        UI["Dashboard window<br/>index.html"]
        MENU["Console menus<br/>start.ps1, RUN.bat"]
        COMMON["Shared functions<br/>rw-common.ps1"]
        CLI["Railway CLI"]
        APP["My app folder"]
        STORE["Settings and sign-in files"]
    end
    subgraph NET["Internet"]
        RW["Railway service"]
        DL["npm registry and GitHub Releases"]
    end
    BAT --> LAUNCH
    BAT --> MENU
    LAUNCH --> SERVER
    SERVER <--> UI
    SERVER --> COMMON
    MENU --> COMMON
    SERVER --> CLI
    MENU --> CLI
    APP --> CLI
    CLI <--> RW
    CLI --> STORE
    COMMON --> STORE
    BAT --> DL
    COMMON --> DL
```

| Part | File | Job | Connects to |
|---|---|---|---|
| 4 bat files | `시작하기.bat` and others | Starting points, install and removal | Window opener, console menus, npm and GitHub |
| Open window | `lib\dashboard\launch.ps1` | Starts the server and checks the window appeared | Window server |
| Window server | `lib\dashboard\server.ps1` | Runs tasks and checks state | Window, shared functions, CLI |
| Dashboard window | `lib\dashboard\index.html` | The screen | Window server |
| Console menus | `lib\start.ps1`, `RUN.bat` | Text menus | Shared functions, CLI |
| Shared functions | `lib\rw-common.ps1` | App folder check, PATH, updates | Settings files, GitHub |
| Railway CLI | Installed separately | Sign-in, deploy, logs | Railway, sign-in file, app folder |

## 13. Security and data flow

**The path your data takes when you press deploy.**

```mermaid
sequenceDiagram
    participant U as User
    participant W as Dashboard window
    participant S as Window server
    participant C as Railway CLI
    participant R as Railway
    U->>W: Press deploy
    W->>S: Run request with one-time token
    S->>C: Check sign-in and project link
    C->>R: Ask for status
    R-->>C: Linked project
    S->>C: Command to upload app folder
    C->>R: Upload app folder as a compressed file
    R-->>C: Build progress
    C-->>S: Saved to a log file
    W->>S: Ask for new log lines
    S-->>W: Progress record
    W-->>U: Show success or failure
```

Order: ① you press → ② the window asks the server on your PC → ③ the server checks the state → ④ the CLI uploads the app folder to Railway → ⑤ the progress appears in the window.

### What leaves your PC

| When | To | What |
|---|---|---|
| Install, update | npm registry, GitHub | Requests for program files |
| Latest-version check | `api.github.com` | Request for version data |
| Internet check | `github.com`, `raw.githubusercontent.com`, `railway.com` | Connection test |
| Sign-in, deploy, logs | Railway | Account sign-in, **the files of your app folder**, commands |
| CLI usage statistics | Railway | What the CLI sends ([how to turn off](#environment-variables), [privacy policy](https://railway.com/legal/privacy)) |

**The code of this kit collects no usage statistics and sends nothing to the kit author.**

### What is stored on your PC

| File | Content | Caution |
|---|---|---|
| `%USERPROFILE%\.railway\config.json` | Sign-in token, project links | **Secret. Never share** |
| `%LOCALAPPDATA%\RailwayOneClickKit\settings.json` | Remembered app folder path | |
| `%LOCALAPPDATA%\RailwayOneClickKit\backup\` | PATH value before a change | |
| `%TEMP%\railway_install.log`, `%TEMP%\railway_uninstall.log` | Install and removal records | May contain paths with your account name |
| `%TEMP%\rwkit-dash-…` | Temporary files of the window | Removed when the window closes |

### Check before you deploy

1. **Secret files can be uploaded too.** Only `.git` and `node_modules` are left out automatically; hidden files such as `.env` are uploaded. Create a `.railwayignore` file in your app folder and list what to leave out. (`.gitignore` may not apply when the folder is not a Git repository.)

```text
.env
.env.*
*.pem
*.key
```

2. Check that the **folder to be uploaded** above the deploy button is right.
3. Before sharing screenshots or logs, hide tokens, sign-in links and personal paths.

### Protections and limits of the kit

| Protection | Detail |
|---|---|
| Server for your PC only | Listens on `127.0.0.1` only, with a new random token every run |
| Fixed actions | The screen cannot send command text or file paths |
| Dangerous folders refused | The table in [8. Settings](#8-settings) |
| Confirmation | Deploy, remove and address buttons in the window; the `1` key for deploy and service removal in the console |
| Update check | When updating a directly installed CLI, the SHA-256 value given by GitHub is compared (nothing is replaced if it is missing or different) and the file is replaced only after it runs |

- **Limit:** on a **first install** without Node.js the file is downloaded from GitHub over HTTPS but its SHA-256 is not compared. For more certainty install Node.js first and use the npm way.
- Someone using the same Windows account can use your sign-in. On a shared PC, **remove** or log out (function 3 of the 30) after use.

## 14. Commands

### Options of the bat files

| Type | Meaning |
|---|---|
| `시작하기.bat` | Start with the window |
| `시작하기.bat --classic` | Console home menu |
| `INSTALL.bat --classic` | Install in the console |
| `RUN.bat --classic` | Console menu with 30 functions |
| `UNINSTALL.bat --classic` | Remove in the console (confirm with key `1`) |

> `--gui` and `--menu` are used internally by the window. In particular `UNINSTALL.bat --gui` **removes without asking**, so do not type it.

### Console home menu

| Number | Menu |
|---|---|
| 1 | Install / update |
| 2 | Sign in |
| 3 | Check sign-in |
| 4 | Show my projects |
| 5 | Frequent tasks |
| 6 | Remove |
| 7 | User guide |
| 8 | Railway dashboard (web) |
| 9 | Self-check / solve problems |
| 0 | Quit |

### Frequent tasks (5 on the home menu)

| Number | Menu | Command run |
|---|---|---|
| 1 | Start a project | `railway init` |
| 2 | Link a project | `railway link` |
| 3 | Deploy (confirm with `1`) | `railway up . --path-as-root` |
| 4 | Redeploy | `railway redeploy -y` |
| 5 | Live logs (stop with Ctrl+C) | `railway logs` |
| 6 | Project status | `railway status` |
| 7 | Show variables | `railway variables` |
| 8 | Open the 30 functions | `RUN.bat --classic` |
| 9 | Change my app folder | |
| 0 | Back | |

Items 1 to 7 need you to be signed in.

### The 30 functions (`RUN.bat`)

| Number | Function | Command |
|---|---|---|
| 1 | Login (browser) | `railway login` |
| 2 | Login (browserless) | `railway login --browserless` |
| 3 | Logout | `railway logout` |
| 4 | Show my account | `railway whoami` |
| 5 | Show version | `railway --version` |
| 6 | Update | npm, scoop or file replacement depending on how it was installed |
| 7 | Start a new project | `railway init` |
| 8 | Link to a project | `railway link` |
| 9 | Unlink | `railway unlink` |
| 10 | List my projects | `railway list` |
| 11 | Project status | `railway status` |
| 12 | Open in browser | `railway open` |
| 13 | Deploy (confirm with `1`) | `railway up . --path-as-root` |
| 14 | Redeploy (no question) | `railway redeploy -y` |
| 15 | Take service down (confirm with `1`) | `railway down -y` |
| 16 | Choose service | `railway service` |
| 17 | Add database or plugin | `railway add` |
| 18 | Live logs | `railway logs` |
| 19 | Build logs | `railway logs --build` |
| 20 | Open shell | `railway shell` |
| 21 | Run a command | `railway run <command>` |
| 22 | SSH | `railway ssh` |
| 23 | Connect to plugin | `railway connect` |
| 24 | Variables | `railway variables` |
| 25 | Choose environment | `railway environment` |
| 26 | Custom domain (shows list, then `1`) | `railway domain list` → `railway domain` |
| 27 | Volumes | `railway volume` |
| 28 | Open documentation | `railway docs` |
| 29 | Help | `railway help` |
| 30 | Type your own command (advanced) | `railway <your input>` |

Type `0`, `q`, `exit` or `종료` to finish.

### Commands run by the window buttons

| Button | Command |
|---|---|
| Deploy | `railway up "<app folder>" --path-as-root --ci` |
| Create a new project and deploy | `railway up "<app folder>" --path-as-root --new -y --ci` |
| Redeploy | `railway redeploy -y` |
| Run log / build log | `railway logs -n 200` / `railway logs --build -n 200` |
| Address list / create public address | `railway domain list --json` / `railway domain --json` |

## 15. Test build deploy

### Build

**There is no build step.** It is a set of script files; extract and use.

### Checking that it works (users)

1. Double-click `시작하기.bat` → a window opening is normal.
2. The four cards on the home screen show a state.
3. (Optional) Install → sign in → app folder → deploy completes the whole flow.

### Automated tests (developers)

Needed: Python 3 (checked with 3.14), Playwright, and Pester 3.4 included in Windows. The tests use **fake tools and a fake user folder**, so they never sign in, deploy or remove anything for real. The PATH tests create and delete a test registry key `HKCU\Software\RailwayKitTest…`.

Run inside the kit folder.

```bat
python -m pip install playwright
python -m playwright install chromium
powershell -NoProfile -Command "Invoke-Pester -Script .\tests"
python -B -m unittest discover -s tests -p "test_*.py"
```

To also test the real folder picker (a window appears briefly), run `set RWKIT_GUI_TESTS=1` first.

**Expected result:** Pester reports 0 failed and Python ends with `OK`.

### Deploy

| What | How |
|---|---|
| Your app | **배포하기** (Deploy) in the window, or `railway up` |
| This kit | Shared as a ZIP of the GitHub `main` branch. There is no server of its own |

### Operating cautions

- Usage fees add up while your app is running. Check usage on the Railway site.
- **Redeploy** runs without asking. **Taking a service down** stops it.
- Anyone can reach an app that has a public address. Give the app its own security, such as sign-in.

## 16. Updating and change history

| What | How |
|---|---|
| Railway CLI | **설치·업데이트 → 업데이트 확인** (Install and update → check) in the window. npm, scoop and direct installs are supported; other methods only get a notice |
| This kit | Download a new ZIP and extract it to a new folder. The remembered app folder is kept in `%LOCALAPPDATA%` and stays |

<details>
<summary><b>2026-12-25 · v1.2.0 · Documentation rewritten, update check tightened</b></summary>

- Korean and English READMEs rewritten with the same structure, with screen images and diagrams.
- Added notes on secret files in uploads, costs and environment variables.
- PDF copies removed. Only the Markdown files are maintained.
- An update file without a SHA-256 value is no longer installed.

</details>

<details>
<summary><b>2026-12-25 · Four faults found in the pre-release check fixed</b></summary>

- Install, menus and removal misbehaved when the kit folder name contained `!` or `^`
- The window stopped at "확인 중" (checking) when the saved app folder was an unreachable network location or the settings were damaged
- No message when the state could not be read
- No message when saving the app folder failed

</details>

<details>
<summary><b>2026-12-25 · Dashboard window added and safety tightened</b></summary>

- Running a `.bat` opens a dashboard window. If it cannot, the console is used.
- Only the remembered app folder is deployed. A whole drive, the user folder, personal folders, system folders and folders mixed with the kit are refused.
- Pressing Ctrl+C at a confirmation no longer lets a deploy or removal go ahead.
- Fixed an update that failed but reported "up to date", and the way PATH is saved.

</details>

<details>
<summary><b>2026-06-19 · Korean one-click launcher and documents</b></summary>

- `시작하기.bat` Korean menu, frequent-tasks menu, deploy confirmation, self-check
- Korean and English guides, Apache License 2.0 applied

</details>

<details>
<summary><b>2026-05-31 · First release (v1.0)</b></summary>

- Install, run and remove `.bat` files published

</details>

## 17. Files and documents

```text
Railway-CLI_One-Click_Kit/
├─ 시작하기.bat
├─ INSTALL.bat
├─ RUN.bat
├─ UNINSTALL.bat
├─ lib/
│  ├─ start.ps1
│  ├─ rw-common.ps1
│  ├─ rw-cli.ps1
│  └─ dashboard/
│     ├─ index.html
│     ├─ launch.ps1
│     └─ server.ps1
├─ tests/
├─ docs/
│  ├─ images/
│  └─ superpowers/
├─ README.md
├─ README.en.md
├─ 사용설명서.md
├─ GUIDE.en.md
├─ LICENSE
└─ NOTICE
```

| Location | Content |
|---|---|
| `lib/` | The program itself. No need to open it |
| `tests/` | Automated tests (developers) |
| `docs/images/` | Screen images used by the README |
| `docs/superpowers/` | Design notes written during development |
| [`사용설명서.md`](사용설명서.md) | Step-by-step guide for beginners (Korean) |
| [`GUIDE.en.md`](GUIDE.en.md) | Step-by-step guide for beginners (English) |
| [`LICENSE`](LICENSE), [`NOTICE`](NOTICE) | License and copyright notices |

For the locations of files on your PC see [13. Security and data flow](#13-security-and-data-flow). The CLI is at `%APPDATA%\npm\railway.cmd` for an npm install and `%LOCALAPPDATA%\Programs\Railway\railway.exe` for a direct install.

## 18. Troubleshooting

First look at the four cards on the **home** screen. In the console, **9 Self-check** on the home menu shows the cause and which number to press.

| Symptom | Cause | What to do |
|---|---|---|
| "Windows protected your PC" | File came from the internet | **More info → Run anyway**, or [unblock](#5-how-to-download) and extract again |
| A console opens instead of the window | No Edge or Chrome, or the window did not open within 30 seconds | Keep using the console or run it again |
| "창과 연결이 끊겼어요" (connection to the window lost) | The server stopped | Close the window and run the `.bat` again |
| `railway` not found after installing | Windows opened earlier do not know the new PATH | Close all windows and run again, or **9 → 2 Refresh PATH** |
| Install failed | Internet, company network or security software | Check the install record. Look for a **blocking notice** from your security software; on a company PC ask your administrator |
| "로그인 상태를 확인하지 못했어요" (cannot check sign-in) | Internet problem | Check the connection, then **다시 확인** (check again) |
| "앱 폴더를 다시 골라 주세요" (choose the app folder again) | Folder moved or not allowed | Choose the app folder again |
| "키트 폴더를 앱 폴더 밖으로 옮겨 주세요" (move the kit out of the app folder) | Kit and app are mixed | Move the kit elsewhere |
| The console says it cannot read the folder name | The name has emoji or letters such as `é` | Rename the folder using Korean, English letters or numbers |
| Deploy failed | Build error, wrong folder or plan limit | **로그 → 빌드 로그 보기** (Logs → build log). Check on the Railway site whether the trial has ended |
| "주소를 가져오지 못했어요" (cannot get the address) | Not linked, or the CLI is old | Check for updates, then try again |
| `railway` still present after removal | Also installed somewhere else | Check the path shown on the removal screen |

## 19. FAQ

**Q. Does it work on macOS or Linux?**
A. No. It is for Windows only.

**Q. Does it cost money?**
A. The kit is free. For Railway fees see the [cost table](#costs).

**Q. Do I need administrator rights?**
A. No.

**Q. Does it delete or change my app code?**
A. No. Deploying only reads and uploads it, and removal keeps it. The "type your own command" item of the 30 functions runs exactly what you type.

**Q. May I use it at work?**
A. The kit is under Apache License 2.0, so commercial use is allowed. The Railway service has its own terms and fees. See [chapter 20](#20-legal-copyright-license-commercial-use).

**Q. Where is the PDF manual?**
A. PDFs are no longer provided as of 2026-12-25. You can print this page from your browser and save it as PDF.

## 20. Legal copyright license commercial use

> General information, not legal advice. No legal effect is guaranteed; read the original texts and ask a professional before important commercial use.

### This kit

- **License:** [Apache License 2.0](LICENSE) (SPDX: `Apache-2.0`)
- **Copyright:** Copyright 2026 SoDam AI Studio
- **Scope:** the code, tests, documents and screen images of this repository

| You may | You must |
|---|---|
| Use commercially, modify, copy, redistribute, sell | Give a copy of `LICENSE` with it |
| Keep your changes private | Mark the files you changed |
| Use the related patents of contributors | Keep the copyright notices and the content of `NOTICE` |
| | Not use the trademarks and names as your own |

### Things that belong to others (not included in the kit)

| Item | Rights and license |
|---|---|
| Railway CLI (`@railway/cli`) | MIT License, Copyright (c) 2023 Railway Corp. ([text](https://github.com/railwayapp/cli/blob/master/LICENSE)). The npm data says `ISC`, but the `LICENSE` of the repository is MIT |
| Node.js | Trademark of the OpenJS Foundation. License in the [official repository](https://github.com/nodejs/node/blob/main/LICENSE) |
| Playwright, Pester (used for tests only) | Apache-2.0 each |
| Windows, Edge | Trademarks and products of Microsoft |
| Chrome | Trademark and product of Google |

- **"Railway"** is a trademark of Railway Corp. This kit is not affiliated with, sponsored by or endorsed by Railway.
- No font files are included in the repository. The text in the screen images was drawn with Windows fonts.

### Using the Railway service

The license of the kit gives no right to use the Railway service. The service is governed by Railway's [terms](https://railway.com/legal/terms), [acceptable use policy](https://railway.com/legal/acceptable-use) and [privacy policy](https://railway.com/legal/privacy). The acceptable use policy forbids, among other things, illegal activity, malware, unauthorised copyrighted material, spam, cryptocurrency mining and reselling of computing resources.

### Warranty and liability

This kit is provided **AS IS** without warranty (Apache-2.0 sections 7 and 8). You are responsible for what you deploy, for fees, for loss of data and for interrupted service.
