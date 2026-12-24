# Railway CLI One-Click Kit

A beginner-friendly kit that lets you **install, use, and remove the Railway CLI** with a few clicks on Windows. You don't need to memorize any commands — running a bat file opens a **dashboard window** (in Korean) that shows **one "what to do now" button**.

> **What is Railway?** A service that runs your app / server / database on the internet and gives it a URL. (e.g. chatbot, backend, API server, Discord bot)
>
> 📄 A **PDF with identical content** ships next to this file → `README.pdf`
> 🇰🇷 Korean (default): `README.md` / `README.pdf`
> 👶 Gentle step-by-step guide: `사용설명서.md` (Korean), `GUIDE.en.md` / `GUIDE.en.pdf` (English)

---

## 1. Quick start (just remember this)

1. **Double-click `시작하기.bat`** (means "Start Here"). → The **dashboard window** opens. (If the CLI is not installed, installing starts right away.)
2. Just press the big **"지금 할 일"** (what to do now) button. The order is **install → log in → pick your app folder → deploy**.
3. Logs and public addresses are in the menu at the top.

That's it.

---

## 1-1. The dashboard window

| File you run | First screen in the window |
|---|---|
| `시작하기.bat` | **Home (홈)** — four status cards (install, login, app folder, project link) and the next-step button |
| `INSTALL.bat` | **Install / update (설치·업데이트)** — installs if missing, otherwise checks for an update right away |
| `RUN.bat` | **Features (기능)** — buttons for all 30 functions (each opens the black console at that function) |
| `UNINSTALL.bat` | **Remove (제거)** — one button, then one confirmation |

- **Only four things are left to you:** approve the login in your browser · pick your app folder (first time) · press deploy · confirm removal.
- **If the window cannot open, the black console opens instead.** The window uses Edge or Chrome.
- **To use the black console:** type `cmd` in the kit folder's address bar, press Enter, then run `시작하기.bat --classic` (same for the other bat files).

**Your app folder (important)**

- Pick the folder that holds your app **once**; it is remembered. **Only the folder shown on screen** is uploaded.
- **Keep the kit folder and your app folder apart.** The kit folder, a folder that contains the kit, a drive root, your user folder (and anything above it), the Windows and Program Files folders, and folders holding credentials (`AppData`, `.ssh`, `.railway`) are refused. So are Desktop, Documents, Downloads, Pictures and OneDrive themselves; an app folder inside them is fine.
- If you linked a project from a folder that contained the kit, **link it again** from the new app folder.
- With no linked project you get **"새 프로젝트를 만들어 배포"** (create a new project and deploy), which creates a project on Railway.
- **"공개 주소 만들기"** (make a public address) creates an address **anyone can open**.

---

## 2. Prerequisites · required programs

| Item | Required? | Notes |
|---|---|---|
| Windows 10 or 11 | ✅ Yes | This kit is Windows-only. |
| Internet connection | ✅ Yes | Needed for install, login, and deploy. |
| Railway account | ✅ Yes (free) | Sign up free at https://railway.com . Login opens your browser. |
| **Node.js** (LTS) | ⛅ Recommended (optional) | Smoothest install. **Without it**, the kit automatically tries another method (downloading the program binary). Get the **LTS** build from https://nodejs.org . |
| Administrator rights | ❌ Not needed | **This kit needs no admin rights. No Windows "User Account Control (UAC)" prompt appears** — the program installs only into your own user folder. |

---

## 3. Download · unblock

1. Put the received **zip file** in any folder.
2. **Before** extracting, right-click the zip → **Properties → check "Unblock" at the bottom → OK**. (This clears the lock Windows places on files downloaded from the internet.)
3. Extract (right-click → Extract All).
4. Double-click **`시작하기.bat`** in the folder.
   - If a blue **"Windows protected your PC"** dialog appears → **More info → Run anyway**.
   - Once `시작하기.bat` runs once, the rest of the files in the folder are **unblocked automatically**.

---

## 4. What's in this folder

| File / folder | What it does |
|---|---|
| **`시작하기.bat`** | Korean guide panel. **Start here.** Detects your PC state and tells you the next step. |
| `INSTALL.bat` | Installs the Railway CLI. (English screen, automatic, **no admin prompt**.) |
| `RUN.bat` | Full **30-function** menu: login, projects, deploy, logs, etc. (English + Korean.) |
| `UNINSTALL.bat` | Clean removal. (Your code files are kept; asks once more.) |
| `lib\dashboard\` | The dashboard window (internal; no need to open). |
| `lib\start.ps1` · `lib\rw-common.ps1` · `lib\rw-cli.ps1` | The Korean console menu and shared functions (internal). |
| `tests\` · `docs\` | For development (tests and design notes). Not needed to use the kit. |
| `사용설명서.md` / `.pdf` | Step-by-step **beginner guide** (Korean). |
| `README.md` / `.pdf` | Korean overview. |
| `README.en.md` / `GUIDE.en.md` (+ `.pdf`) | This English overview and guide. |
| `LICENSE` / `NOTICE` | License and copyright notices. |

---

## 5. Home menu at a glance (`시작하기.bat`)

When you run the console version (`시작하기.bat --classic`), this menu appears. Above it you see your **PC state** (Node.js / Railway / login) and a one-line **"what to do now"**.

| No. | Menu | Description |
|---|---|---|
| **1** | Install / Update | Installs or updates the Railway CLI. |
| **2** | Login | Connects to your Railway account via browser. |
| **3** | Check login status | Shows who you are logged in as. |
| **4** | View my projects | Lists your Railway projects. |
| **5** | **Common tasks** | Easy menu for deploy/logs/status (see section 6). |
| **6** | Remove | Clean uninstall (your code is kept). |
| **7** | User manual | Opens the beginner guide (`사용설명서.md`). |
| **8** | Railway dashboard | Opens the Railway web console in your browser. |
| **9** | **Health check / troubleshoot** | Self-diagnosis when stuck (see section 7). |
| **0** | Quit | Closes the panel. |

---

## 6. [5] Common tasks (the easy menu)

Pressing **[5]** opens a small Korean menu of the most-used actions (arrow-key selection) instead of the scary 30-item English menu.

| No. | Menu | What it does | Safety gate |
|---|---|---|---|
| 1 | Init project | Creates a new Railway project for the app folder (`railway init`) | — |
| 2 | Link project | Links the app folder to an existing project (`railway link`) | — |
| 3 | **Deploy** | Publishes the app folder **to the internet** (`railway up`) | **Press 1** |
| 4 | Redeploy | Re-publishes the latest (`railway redeploy`) | — |
| 5 | View live logs | Live server logs (`railway logs`) | Stop: Ctrl+C |
| 6 | Project status | Current link/deploy status (`railway status`) | — |
| 7 | View variables | List of settings (`railway variables`) | — |
| 8 | Open all 30 functions | Opens the advanced menu (`RUN.bat`) in a new window | — |
| 9 | Change app folder | Picks the folder to upload again | — |
| 0 | Back | Returns home | — |

> **Deploy (3) publishes to the internet**, so it shows the folder and asks once: **1 = deploy / 2 = cancel**. Nothing to type.

---

## 7. [9] Health check / troubleshoot (when stuck!)

Pressing **[9]** runs an **automatic check** on one screen and tells you, in Korean, **what to press** for each item.

- Whether Node.js is present
- Whether the Railway CLI is present / its version / install location
- Whether you are logged in
- **Internet connection** (checks railway.com within ~4 seconds)

Then it offers **quick fixes**:

| No. | Action | When to use |
|---|---|---|
| 1 | Reinstall / update | When install failed or broke |
| 2 | **Refresh PATH** | **When you just installed but it still shows "missing"** (makes it recognized without reopening) |
| 3 | Re-check | After a fix, re-run the check |
| 0 | Back | Home |

---

## 8. All 30 functions (`RUN.bat`)

The full menu for advanced users. Press a button on the window's **Features (기능)** screen, or run `RUN.bat --classic`. Each line shows **number · Korean · English**.

**ACCOUNT** — 1 Login (browser) · 2 Login (no browser) · 3 Logout · 4 Show current user
**VERSION** — 5 Show version · 6 Update
**PROJECT** — 7 Init new project · 8 Link to project · 9 Unlink · 10 List projects · 11 Project status · 12 Open in browser
**DEPLOY** — 13 **Deploy (up)** *1/2* · 14 **Redeploy** · 15 **Take down** *1/2* · 16 Select service · 17 Add database/plugin
**LOGS + SHELL** — 18 Live logs · 19 Build logs · 20 Open shell · 21 Run command · 22 SSH · 23 Connect to plugin
**CONFIG** — 24 Variables · 25 Environment · 26 Custom domain *lists first, then asks 1/2* · 27 Volumes
**HELP** — 28 Open docs · 29 Help · 30 Run custom command
- 0 Quit (q / exit / 종료 also work)

> Stray spaces in the number (e.g. ` 13 `) are handled automatically. Pressing an invalid number just returns to the menu — nothing breaks.

---

## 9. Standard workflow (start to finish)

```
[Download + Unblock]
        ↓
  Double-click 시작하기.bat → dashboard window
        ↓
  Install (automatic)              ← once
        ↓
  Log in (approve in browser)      ← once
        ↓
  Pick your app folder             ← once
        ↓
  Deploy                           ← upload to Railway
        ↓
  Check logs · make a public address
        ↓
  (done?) Remove  ← optional
```

---

## 10. By task (install · run · use · remove)

### Install
1. Double-click `시작하기.bat` or `INSTALL.bat` → the window starts installing. **Don't close it; wait** (usually 1–10 min).
2. Success when the window says **"설치돼 있어요"** (installed).
3. No Node.js? The kit tries another method automatically. If it still fails, install LTS from https://nodejs.org and run it again.

### Run
- Always start with **`시작하기.bat`** (dashboard window).
- If the window cannot open, the black console opens instead. To go straight to the console, add `--classic` after the file name.

### Use (up to deploy)
1. **로그인** (log in) button → approve in the browser (once).
2. **앱 폴더 고르기** (pick app folder) → choose the folder with your code (once).
3. **배포하기** (deploy), or **새 프로젝트를 만들어 배포** if no project is linked.
4. Check the **로그** (logs) menu at the top.

### Remove
1. Double-click `UNINSTALL.bat` (or the window's **제거** menu).
2. Read what gets deleted, then **제거하기 → 제거**. (In the console: press `1`.)
3. The program, login info, project links, and the remembered app folder are removed. **Your code files, Node.js, and your apps on Railway's servers are kept.**

---

## 11. Command reference (menu ↔ actual Railway command)

What the kit runs under the hood. You don't need to memorize these.

| Task | Railway command | Menu |
|---|---|---|
| Login (browser) | `railway login` | Home[2], RUN 1 |
| Login (no browser) | `railway login --browserless` | RUN 2 |
| Logout | `railway logout` | RUN 3 |
| Who am I | `railway whoami` | Home[3], RUN 4 |
| Version | `railway --version` | RUN 5 |
| Update | `npm install -g @railway/cli@latest` (npm) · downloaded binary is replaced with the latest · `scoop update railway` | Window install/update, Home[1], RUN 6 |
| Init project | `railway init` | [5]→1, RUN 7 |
| Link project | `railway link` | [5]→2, RUN 8 |
| Unlink | `railway unlink` | RUN 9 |
| List projects | `railway list` | Home[4], RUN 10 |
| Project status | `railway status` | [5]→6, RUN 11 |
| Open in browser | `railway open` | RUN 12 |
| **Deploy (up)** | window `railway up "<app folder>" --path-as-root --ci` (adds `--new -y` for a new project) · console `railway up . --path-as-root` | Window deploy, [5]→3, RUN 13 |
| Redeploy | `railway redeploy -y` | Window deploy, [5]→4, RUN 14 |
| Take down | `railway down -y` (after confirmation) | RUN 15 |
| Select service | `railway service` | RUN 16 |
| Add DB/plugin | `railway add` | RUN 17 |
| Live logs | `railway logs` | [5]→5, RUN 18 |
| Build logs | `railway logs --build` | RUN 19 |
| Open shell | `railway shell` | RUN 20 |
| Run command | `railway run <cmd>` | RUN 21 |
| SSH | `railway ssh` | RUN 22 |
| Connect plugin | `railway connect` | RUN 23 |
| Variables | `railway variables` | [5]→7, RUN 24 |
| Environment | `railway environment` | RUN 25 |
| Public address | `railway domain list` (view) → `railway domain` after confirmation (create) | Window address screen, RUN 26 |
| Volumes | `railway volume` | RUN 27 |
| Docs | `railway docs` | RUN 28 |
| Help | `railway help` | RUN 29 |
| Custom | `railway <your args>` | RUN 30 |

> Install uses `npm install -g @railway/cli` by default; if Node.js is missing, it auto-downloads the **binary from GitHub Releases**.

---

## 12. Troubleshooting · error handling

First look at the four cards on the window's **Home** (in the console: **[9] Health check**).

| Screen / symptom | Cause | Do this |
|---|---|---|
| "Windows protected your PC / blocked" | Downloaded file is locked | Right-click → Properties → **Unblock** → OK. Or **More info → Run anyway**. |
| `RAILWAY CLI IS NOT INSTALLED` | Not installed yet | Home **[1] Install / Update**. |
| Installed but `railway ... not found` | Current window doesn't know the new program yet | **[9] → [2] Refresh PATH**, or close all windows and rerun `시작하기.bat`. |
| `Node.js` warning | No Node.js | Leave it; the kit tries another way. Else install **LTS** from https://nodejs.org and rerun [1]. |
| `The install did not finish` etc. | Internet / antivirus / corporate network block | Check **[9] → Internet**. Turn off antivirus for 10 min and retry. Try a personal network if on a corporate one. |
| Deploy fails | Wrong app folder or build error | Check the app folder shown, then **로그 → 빌드 로그 보기** (build log). |
| "키트 폴더를 앱 폴더 밖으로 옮겨 주세요" | The kit is inside your app folder | Move the kit elsewhere, or pick another app folder. |
| "확인 못 함" (could not check) | Internet connection etc. | Check the connection and press **다시 확인**. |
| The black console opens instead of the window | No Edge/Chrome, or over 30 seconds | Use the console, or run it again. |
| Wrong number in menu | — | It just returns to the menu. No harm. |
| Korean panel won't open | PowerShell blocked etc. | Double-click `INSTALL.bat → RUN.bat → UNINSTALL.bat` (English). |

---

## 13. File · document · config · log locations

| What | Path |
|---|---|
| This kit folder | Wherever you extracted it |
| Railway CLI (default) | `%APPDATA%\npm\railway.cmd` (npm install) |
| Railway CLI (fallback) | `%LOCALAPPDATA%\Programs\Railway\railway.exe` (no Node) |
| Login and project link info | `%USERPROFILE%\.railway\config.json` |
| Remembered app folder | `%LOCALAPPDATA%\RailwayOneClickKit\settings.json` |
| Backup made before PATH changes | `%LOCALAPPDATA%\RailwayOneClickKit\backup\` |
| Install log | `%TEMP%\railway_install.log` |
| Uninstall log | `%TEMP%\railway_uninstall.log` |
| Korean guide | `사용설명서.md` / `사용설명서.pdf` |
| Korean overview | `README.md` / `README.pdf` |
| English overview/guide | `README.en.md`·`README.en.pdf` / `GUIDE.en.md`·`GUIDE.en.pdf` |
| License / notice | `LICENSE` / `NOTICE` |

> `%APPDATA%`, `%TEMP%` etc. are aliases for folders in your user account. Paste them into the File Explorer address bar to jump there.

---

## 13-1. Environment variables · build · test

- **Environment variables:** This kit (`*.bat` / `lib\start.ps1`) **needs no environment variables of its own.** Just extract and run.
  - Environment variables for your Railway *service* (your app's settings) are managed via full menu **24 Variables** or **[5] → [7] View variables** (`railway variables`).
  - Login info (token) is stored at `%USERPROFILE%\.railway\config.json`. **It is secret — be careful when sharing or screenshotting.**
- **Build:** **There is no build step.** This kit is a set of scripts that need no compilation — extract and use.
- **Test (follow along):**
  1. Double-click `시작하기.bat` → the dashboard window opens = OK.
  2. The four cards on Home (install, login, app folder, link) show a state = OK.
  3. (Optional) install → log in → app folder → deploy completing = full flow OK.

---

## 14. Safety notes (please read)

- **No administrator (UAC) prompt appears.** The program installs only into your user folder, so admin rights aren't required.
- Hard-to-undo actions require **confirmation**:
  - **Deploy**: the folder to be uploaded is shown. Window: the deploy button; console: key `1`.
  - **Take down** (console): key `1`. **Redeploy** does not ask.
  - **Public address**: created only after the notice that anyone can open it.
  - **Remove**: asks once more.
- **Cost notice:** Railway uses usage-based pricing / free credits. Heavy usage may incur charges — check your https://railway.com dashboard. **This kit itself has no cost.**
- Login info (`config.json`) and variables may contain **secret values**. Be careful not to expose them in screenshots or shares.

---

## 15. License · copyright · commercial use

> This section is general information, not legal advice. Verify the originals at each official source before commercial distribution.

### This kit
- **License: Apache License 2.0** — © 2026 SoDam AI Studio. Full text in `LICENSE`.
- **Commercial use allowed**: Apache-2.0 permits commercial use, modification, and redistribution, provided you **keep the copyright notice and the `NOTICE` file** and state changes (includes a patent license clause).

### Third-party tools installed
- **Railway CLI (`@railway/cli`)**: **MIT License** — © 2023 Railway Corp.
  - Verified: the `LICENSE` in the official repo https://github.com/railwayapp/cli is MIT (SPDX: `MIT`).
  - Note: the npm package metadata has previously shown `ISC`, but the **authoritative source (the repository LICENSE) is MIT**.
  - MIT also permits commercial use; the condition is **keeping the copyright notice**.
- **Node.js**: a trademark of the OpenJS Foundation. https://nodejs.org

### Trademark · non-affiliation
- This kit is an **independent helper, not affiliated with, endorsed by, or sponsored by** Railway.
- **"Railway"** is a trademark of Railway Corp., used here for identification only.

### Service terms (important)
- The kit/CLI licenses (Apache-2.0 / MIT) are **software licenses only**.
- **Commercial use of the Railway service itself** is governed by **Railway Corp.'s Terms of Service and pricing** (not by this kit). See https://railway.com .

### Warranty disclaimer · liability
- The kit and CLI are provided **"AS IS" with no warranty of any kind** (both Apache-2.0 and MIT disclaim warranty).
- **You are responsible** for any data loss, charges, or service impact during install, deploy, or removal.

---

## 16. Need more help?

- Read the step-by-step **`사용설명서.md`** (Korean) or **`GUIDE.en.md`** (English) first.
- When stuck: the window's **도움말** (help) menu, or `시작하기.bat --classic` → **[9] Health check**.
- Official Railway docs: menu **[8] Dashboard** or `RUN.bat` 28 (`railway docs`).
