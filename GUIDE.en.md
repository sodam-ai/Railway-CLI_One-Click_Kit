# Beginner Guide — Railway CLI One-Click Kit

Written so that even first-time users of computers, the internet, or AI tools can follow along, describing **exactly what you see on screen**. Hard terms are explained in parentheses.

> **Railway** = a service that runs your app / server / database **on the internet** and gives it a URL. (e.g. chatbot, backend, API)
>
> 🇰🇷 Korean: [`사용설명서.md`](사용설명서.md)
> 📘 Full reference: [`README.en.md`](README.en.md)

---

## 0. Before you start (just one thing)

**Double-click `시작하기.bat`** (means "Start Here") in the folder.
A **dashboard window** (in Korean) opens with one big **"지금 할 일"** (what to do now) button. Just keep pressing it.

> - A black window flashing for a moment is normal.
> - If the window cannot open, a black console menu appears instead. Choose with **Up/Down arrows + Enter**, or **number keys**.
> - **No administrator (UAC) prompt appears.** This kit needs no admin rights. (If some other admin prompt appears, it's unrelated to this kit.)

![Home screen of the dashboard window: four status cards and the deploy button](docs/images/dashboard-home.png)

*The screen was made with sample data.*

---

## 0-1. If a file won't open or you see a "protected" warning (unblock downloads)

Windows sometimes **locks** files downloaded from the internet for safety. Just unblock them.

- **Way 1 (easiest):** **Before** extracting, right-click the zip → **Properties → check "Unblock" at the bottom → OK**, then extract.
- **Way 2:** Right-click `시작하기.bat` → **Properties → check "Unblock" → OK**, then double-click.
- If a blue **"Windows protected your PC"** dialog appears → **More info → Run anyway**.

> **Way 1** is best: it unblocks every file at once, so the other `.bat` files do not warn you later.

---

## 1. Install (once)

1. Double-click `시작하기.bat`. If the CLI is missing, **the window starts installing by itself**.
2. **Don't close the window; wait** (usually 1–10 min).
   - ✅ **No admin prompt appears.** Just wait.
3. Success when the window says **"설치돼 있어요"** (installed). Login starts next.

**If it says "Node.js is missing"?**
→ The kit still **tries another method (downloading the program binary) automatically**. If that also fails, get it yourself:
1. Open https://nodejs.org in a browser
2. Download the **LTS** version (16 or later works, latest LTS advised) and install
3. Close the window and **run `시작하기.bat` again**

> If it says "railway not found" right after install → close all windows and reopen `시작하기.bat`.

---

## 2. Login (connect your Railway account, once)

1. Press the window's **로그인** (log in) button.
2. A browser opens automatically → **log in / Authorize with your Railway account**.
   - No account? Sign up free at https://railway.com first.
3. When you see "success", close the browser and return to the window.

> - Login is one-time; it remembers you afterward.
> - Verify: the "로그인" card on **Home** shows your name.
> - If the browser does not open, press **"브라우저가 안 열리면 여기를 누르세요"** in the window.

---

## 3. A tour of the window (top menu)

| Menu | What it does |
|---|---|
| **홈** (Home) | Four status cards (install, login, app folder, link) and the next-step button |
| **설치·업데이트** (Install) | Install, or check for an update |
| **배포** (Deploy) | Deploy · redeploy · change app folder |
| **로그** (Logs) | Run log · build log |
| **공개 주소** (Address) | View addresses · make a new one |
| **기능** (Features) | All 30 functions (each opens the black console there) |
| **제거** (Remove) | Uninstall |
| **도움말** (Help) | Open the guide · open your app folder |

---

## 4. Prepare → Deploy (order matters!)

Order: **Log in → pick app folder → Deploy**

1. **Keep the kit folder and your app folder apart.** If the kit is inside the app folder, nothing is deployed.
2. Press **앱 폴더 고르기** and choose the folder with your app (code). It is remembered.
3. Press **배포하기** (deploy). With no linked project you get **새 프로젝트를 만들어 배포** (create a new project and deploy).
   - Already have a project? In the **배포** menu press **이미 있는 프로젝트에 연결**. If the console asks in English, choose with **arrow keys (↑↓) and Enter**.
4. Verify in the **로그** (logs) menu.
5. To show it to others, use **공개 주소 만들기** in the address menu. It creates an address **anyone can open**.

> Deploy = running your app **on Railway's servers**. The **folder to be uploaded** is written above the button — read it, then press.

⚠️ **Files holding passwords or keys (`.env` and so on) are uploaded too unless you exclude them.** Create a file named `.railwayignore` in your app folder and write one file name per line.

```text
.env
.env.*
*.pem
*.key
```

---

## 5. When stuck — Health check (self-diagnosis)

Look at the four cards on **Home** first. For more detail, use the console (`시작하기.bat --classic`) → **[9] Health check / troubleshoot**.

[9] auto-checks on one screen **Node.js · Railway · install location · login · internet** and tells you **what's wrong and what to press**.

Quick-fix buttons:
- **[1]** Reinstall / update
- **[2]** Refresh PATH — instant fix *when you just installed but it shows "missing"*
- **[3]** Re-check
- **[0]** Back

---

## 6. Remove (uninstall)

1. Double-click `UNINSTALL.bat` (or the window's **제거** menu).
2. Read what will be deleted, then press **제거하기 → 제거**.
3. The program, login info, project links, and the remembered app folder are removed.

**Don't worry — removal keeps:**
- Your **app (code) files**
- **Node.js**
- Your **apps already on Railway's servers**

> A `.railway` folder inside your app folder, if any, is left as it is.
>
> ⚠️ Apps on Railway keep running and **may keep costing money.** To finish completely, delete the service or project on the Railway site.

---

## 7. When an error appears (don't panic)

| Screen | Do this |
|---|---|
| "Windows protected your PC / blocked" | Right-click → Properties → **Unblock** → OK. Or **More info → Run anyway** |
| `RAILWAY CLI IS NOT INSTALLED` | Double-click `INSTALL.bat` |
| Installed but `railway ... not found` | Close all windows and run it again |
| Node.js warning | Leave it; it tries another way. Else install **LTS** from https://nodejs.org and install again |
| `install did not finish`-like message | Check the internet. Look for a **blocking notice** from your security software; on a company PC ask your administrator |
| Deploy fails | Check the folder shown, then **로그 → 빌드 로그 보기** (build log) |
| "키트 폴더를 앱 폴더 밖으로 옮겨 주세요" | Move the kit out of your app folder, or pick another folder |
| "확인 못 함" (could not check) | Check the internet and press **다시 확인** |
| Wrong number in a menu | It just returns to the menu. No harm |
| Korean panel won't open | Double-click `INSTALL.bat → RUN.bat → UNINSTALL.bat` (English) |

---

## 8. FAQ

**Q. Must I memorize commands?**
A. No. Just press the buttons in the window. (Advanced users can type commands directly via the full menu (RUN.bat) **30. Run custom command**.)

**Q. Do I need administrator rights?**
A. No. **No admin prompt appears.** The program installs only into your user folder.

**Q. Does it cost money?**
A. The kit is free. Railway gives a 30-day trial ($5), after which you choose a free or paid plan. Heavy usage costs money — check https://railway.com/pricing and your dashboard. ([Cost table](README.en.md#costs))

**Q. What if I press the wrong thing?**
A. The folder to be uploaded is written above the deploy button, and removal asks once more. In the console, deploy and take down ask `1` (go) / `2` (cancel). A running task has a **중단** (stop) button.

**Q. Where are my files / logs / config?**
A. Login info `%USERPROFILE%\.railway\config.json`, install log `%TEMP%\railway_install.log`. (See `README.en.md` section 13 for full locations.)

---

For the full reference, command table, and license, see **`README.en.md`**.
