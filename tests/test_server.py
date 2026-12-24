"""Window server. Run: python -m unittest discover -s tests -p test_server.py"""
import json, os, re, shutil, subprocess, tempfile, time, unittest, urllib.error, urllib.request, winreg
from pathlib import Path
from kit_copy import make_copy, calls, real_user_path, TEST_KEY, remove_tree

HERE = Path(__file__).resolve().parent

def setUpModule():
    global REAL_PATH, EDGE, BUILD
    REAL_PATH = real_user_path()
    BUILD = Path(tempfile.mkdtemp(prefix="rwkit-edge-"))
    EDGE = BUILD / "msedge.exe"
    subprocess.run(["powershell", "-NoProfile", "-Command",
                    f"Add-Type -Path '{HERE / 'fakes' / 'edge.cs'}' -OutputType ConsoleApplication -OutputAssembly '{EDGE}'"],
                   check=True, capture_output=True, timeout=60)

def tearDownModule():
    shutil.rmtree(BUILD, True)
    try: winreg.DeleteKey(winreg.HKEY_CURRENT_USER, TEST_KEY)
    except OSError: pass
    assert real_user_path() == REAL_PATH, "the REAL user PATH changed during the tests"

class Base(unittest.TestCase):
    KIT = "kit"
    APP = "내 앱 (1) & go!"

    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="rwkit-"))
        self.addCleanup(remove_tree, self.tmp)
        self.kit, self.env, self.log = make_copy(self.tmp, self.KIT)
        self.env["FAKE_BROWSER"] = str(EDGE)   # Windows rewrites ProgramFiles for child processes, so it cannot hide Edge
        self.edge_log = self.tmp / "edge.txt"
        self.env["FAKE_EDGE_LOG"] = str(self.edge_log)
        self.app = self.tmp / self.APP
        self.app.mkdir()
        self.port = self.token = None
        self.addCleanup(self.stop_server)

    def state(self, name, value=""):
        (self.tmp / "state" / name).write_text(value, encoding="utf-8")

    def remember(self, folder):
        data = self.tmp / "local" / "RailwayOneClickKit"
        data.mkdir(parents=True, exist_ok=True)
        (data / "settings.json").write_text(json.dumps({"appFolder": str(folder)}), encoding="utf-8")

    def launch(self, screen="home", command=None):
        command = command or ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
                              str(self.kit / "lib" / "dashboard" / "launch.ps1"), "-Screen", screen]
        with open(self.tmp / "launch.txt", "wb") as out:
            rc = subprocess.run(command, env=self.env, cwd=str(self.kit), stdin=subprocess.DEVNULL,
                                stdout=out, stderr=out, timeout=60).returncode
        return rc

    def open_window(self, screen="home", command=None):
        rc = self.launch(screen, command)
        self.assertEqual(rc, 0, (self.tmp / "launch.txt").read_bytes().decode("cp949", "replace"))
        for _ in range(100):
            if self.edge_log.exists() and "--app=" in self.edge_log.read_text(encoding="utf-8-sig"):
                break
            time.sleep(0.1)
        self.url = re.search(r"--app=(\S+)", self.edge_log.read_text(encoding="utf-8-sig")).group(1)
        m = re.match(r"http://127\.0\.0\.1:(\d+)/\?k=([0-9a-f]+)&s=(\w+)$", self.url)
        self.assertTrue(m, self.url)
        self.port, self.token, self.screen = int(m.group(1)), m.group(2), m.group(3)

    def double_click(self, bat):
        return f'cmd /d /s /c ""{self.kit / bat}""'   # quoting that survives & and ( ) in the path

    def workdirs(self):
        return list((self.tmp / "temp").glob("rwkit-dash-*"))

    def stop_server(self):
        for d in self.workdirs():
            try: pid = (d / "ready").read_text().split()[2]
            except (OSError, IndexError): continue
            subprocess.run(["taskkill", "/T", "/F", "/PID", pid], capture_output=True)

    def request(self, path, body=None, token=None, host=None, raw=False):
        headers = {"X-Kit-Token": self.token if token is None else token}
        if host: headers["Host"] = host
        data = None if body is None else json.dumps(body).encode("utf-8")
        req = urllib.request.Request(f"http://127.0.0.1:{self.port}{path}", data=data, headers=headers,
                                     method="GET" if body is None else "POST")
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                text, code = r.read().decode("utf-8"), r.status
        except urllib.error.HTTPError as e:
            text, code = e.read().decode("utf-8"), e.code
        return (code, text) if raw else (code, json.loads(text) if text else None)

    def run_act(self, act, **more):
        return self.request("/api/run", {"act": act, **more})

    def finish(self):
        off, text = 0, ""
        for _ in range(300):
            _, r = self.request(f"/api/log?from={off}")
            off, text = r["off"], text + r["text"]
            if not r["running"] and r["rc"] is not None:
                _, r = self.request(f"/api/log?from={off}")
                return r["rc"], text + r["text"]
            time.sleep(0.2)
        self.fail("run did not finish: " + text)

    def rows(self, command):
        return [c for c in calls(self.log, "railway") if c["args"] and c["args"][0] == command]

class Guard(Base):
    def test_wrong_token_or_host_is_403(self):
        self.open_window()
        self.assertEqual(self.request("/api/info", token="0" * 32)[0], 403)
        self.assertEqual(self.request("/api/info", host="evil.example:80")[0], 403)

    def test_page_carries_a_nonce_and_strict_csp(self):
        self.open_window("uninstall")
        self.assertEqual(self.screen, "uninstall")
        req = urllib.request.Request(self.url)
        with urllib.request.urlopen(req, timeout=30) as r:
            csp, html = r.headers["Content-Security-Policy"], r.read().decode("utf-8")
        self.assertIn("default-src 'none'", csp)
        self.assertNotIn("__KIT_", html)

    def test_unknown_act_and_item_and_url_are_refused(self):
        self.open_window()
        self.assertEqual(self.run_act("rm -rf")[0], 400)
        for item in ("31", "0", "x", "1 & calc"):
            self.assertEqual(self.request("/api/console", {"item": item})[0], 400, item)
        for url in ("http://railway.com", "file:///c:/", "https://a.com\" & calc"):
            self.assertEqual(self.request("/api/open", {"kind": "url", "url": url})[0], 400, url)

    def test_internet_facing_acts_need_confirm(self):
        self.remember(self.app); self.open_window()
        for act in ("deploy", "deploy-new", "redeploy", "domain-create", "uninstall"):
            self.assertEqual(self.run_act(act), (400, {"err": "confirm"}), act)
        self.assertEqual(self.rows("up") + self.rows("redeploy") + self.rows("domain"), [])

class Deploy(Base):
    def test_only_the_saved_app_folder_is_uploaded(self):
        self.remember(self.app); self.open_window()
        code, _ = self.run_act("deploy", confirm=True, folder=str(self.kit))
        self.assertEqual(code, 200)
        rc, text = self.finish()
        self.assertEqual(rc, 0, text)
        row = self.rows("up")[0]
        self.assertEqual(row["args"], ["up", str(self.app), "--path-as-root", "--ci"])
        self.assertEqual(os.path.normcase(row["cwd"]), os.path.normcase(str(self.app)))
        self.assertIn("Deploy complete", text)
        self.assertNotIn("\x1b", text)

    def test_deleted_folder_is_refused(self):
        self.remember(self.app); self.open_window()
        self.app.rmdir()
        self.assertEqual(self.run_act("deploy", confirm=True), (400, {"err": "folder"}))
        self.assertEqual(self.rows("up"), [])

    def test_new_project_only_when_certainly_unlinked(self):
        self.remember(self.app); self.open_window()
        self.assertEqual(self.run_act("deploy-new", confirm=True), (400, {"err": "link"}))
        self.state("offline")
        self.assertEqual(self.run_act("deploy-new", confirm=True), (400, {"err": "link"}))
        self.assertEqual(self.run_act("deploy", confirm=True), (400, {"err": "link"}))
        self.assertEqual(self.rows("up"), [])
        (self.tmp / "state" / "offline").unlink(); self.state("unlinked")
        self.assertEqual(self.run_act("deploy", confirm=True), (400, {"err": "link"}))
        self.assertEqual(self.run_act("deploy-new", confirm=True)[0], 200)
        self.finish()
        self.assertEqual(self.rows("up")[0]["args"], ["up", str(self.app), "--path-as-root", "--new", "-y", "--ci"])

    def test_workspace_must_be_one_of_mine(self):
        self.remember(self.app); self.state("unlinked"); self.state("two_workspaces"); self.open_window()
        self.assertEqual(self.run_act("deploy-new", confirm=True), (400, {"err": "workspace"}))
        self.assertEqual(self.run_act("deploy-new", confirm=True, workspace="x\" & calc"), (400, {"err": "workspace"}))
        self.assertEqual(self.run_act("deploy-new", confirm=True, workspace="ws-2")[0], 200)
        self.finish()
        self.assertEqual(self.rows("up")[0]["args"][-2:], ["-w", "ws-2"])

    def test_other_project_commands(self):
        self.remember(self.app); self.open_window()
        for act, confirm, args in [("redeploy", True, ["redeploy", "-y"]), ("logs", False, ["logs", "-n", "200"]),
                                   ("build-logs", False, ["logs", "--build", "-n", "200"]),
                                   ("domain-list", False, ["domain", "list", "--json"]),
                                   ("domain-create", True, ["domain", "--json"]), ("login", False, ["login"])]:
            self.assertEqual(self.run_act(act, confirm=confirm)[0], 200, act)
            self.finish()
            self.assertEqual(calls(self.log, "railway")[-1]["args"], args, act)

    def test_one_task_at_a_time_and_it_can_be_stopped(self):
        self.remember(self.app); self.state("login_sleep", "60"); self.open_window()
        self.assertEqual(self.run_act("login")[0], 200)
        self.assertEqual(self.run_act("logs")[0], 409)
        for _ in range(50):   # the sign-in address must be readable while login is still waiting
            _, r = self.request("/api/log?from=0")
            if "https://railway.com/oauth" in r["text"]: break
            time.sleep(0.2)
        self.assertIn("https://railway.com/oauth", r["text"])
        self.assertTrue(r["running"])
        self.request("/api/stop", {})
        rc, _ = self.finish()
        self.assertNotEqual(rc, 0)

class State(Base):
    def test_info(self):
        self.remember(self.app); self.state("version", "5.1.0"); self.open_window("install")
        code, info = self.request("/api/info")
        self.assertEqual(code, 200)
        self.assertEqual((info["rw"]["version"], info["rw"]["method"], info["screen"], info["running"]),
                         ("5.1.0", "npm", "install", False))
        self.assertEqual(info["folder"], {"path": str(self.app), "reason": ""})

    def test_account_states(self):
        self.remember(self.app); self.open_window()
        _, a = self.request("/api/account")
        self.assertEqual((a["login"], a["link"], a["project"], a["who"]), ("in", "linked", "demo-project", "Tester"))
        self.assertEqual(a["workspaces"], [{"id": "ws-1", "name": "Mine"}])
        self.state("unlinked")
        self.assertEqual(self.request("/api/account")[1]["link"], "none")
        self.state("logged_out")
        self.assertEqual(self.request("/api/account")[1]["login"], "out")
        (self.tmp / "state" / "logged_out").unlink(); self.state("expired")
        self.assertEqual(self.request("/api/account")[1]["login"], "out")

    def test_a_hanging_cli_reads_as_unknown(self):
        self.remember(self.app); self.state("whoami_sleep", "40"); self.open_window()
        start = time.time()
        _, a = self.request("/api/account")
        self.assertEqual(a["login"], "unknown")
        self.assertLess(time.time() - start, 35)

    def test_picking_a_folder(self):
        self.env["FAKE_PICK"] = str(self.kit)
        self.open_window()
        self.assertEqual(self.request("/api/pick-folder", {})[1], {"path": str(self.kit), "reason": "kit"})
        self.assertEqual(self.request("/api/info")[1]["folder"], {"path": None, "reason": "missing"})

    def test_an_unreachable_app_folder_does_not_break_the_window(self):
        data = self.tmp / "local" / "RailwayOneClickKit"
        data.mkdir(parents=True, exist_ok=True)
        (data / "settings.json").write_text('{"appFolder":"\\\\\\\\no-such-host-rwkit\\\\share\\\\app"}', encoding="utf-8")
        self.open_window()
        status, info = self.request("/api/info")
        self.assertEqual((status, info.get("folder")), (200, {"path": None, "reason": "missing"}))

    def test_a_folder_that_cannot_be_saved_is_reported(self):
        other = self.tmp / "other-app"
        other.mkdir()
        self.remember(self.app)
        settings = self.tmp / "local" / "RailwayOneClickKit" / "settings.json"
        os.chmod(settings, 0o444)
        self.addCleanup(os.chmod, settings, 0o666)
        self.env["FAKE_PICK"] = str(other)
        self.open_window()
        self.assertEqual(self.request("/api/pick-folder", {}), (200, {"path": str(other), "reason": "save-failed"}))
        self.assertEqual(self.request("/api/info")[1]["folder"]["path"], str(self.app))

    def test_install_and_update_run_without_questions_in_the_kit_folder(self):
        self.remember(self.app)
        self.state("version", "6.0.0"); self.env["FAKE_LATEST"] = "6.0.0"; self.open_window("install")
        for act in ("install", "update"):
            self.assertEqual(self.run_act(act)[0], 200, act)
            rc, text = self.finish()
            self.assertEqual(rc, 0, text)
            self.assertIn("이미 최신", text, act)
        self.state("version", "5.0.0")   # out of date, so update really runs npm
        self.assertEqual(self.run_act("update")[0], 200)
        rc, text = self.finish()
        self.assertEqual(rc, 1, text)
        installs = [c for c in calls(self.log, "npm") if c["args"][:1] == ["install"]]
        self.assertEqual([os.path.normcase(c["cwd"]) for c in installs], [os.path.normcase(str(self.kit))])

    def test_uninstall_runs_the_uninstall_bat_after_confirm(self):
        self.remember(self.app); self.open_window("uninstall")
        self.assertEqual(self.run_act("uninstall", confirm=True)[0], 200)
        rc, text = self.finish()
        self.assertEqual(rc, 0, text)
        self.assertTrue(self.rows("logout"), text)
        self.assertFalse((self.tmp / "local" / "RailwayOneClickKit" / "settings.json").exists())

class Lifecycle(Base):
    KIT = "키트 & 복사 (1)"

    def test_the_bat_opens_the_window_from_an_awkward_path(self):
        self.open_window(command=self.double_click("시작하기.bat"))
        self.assertEqual(self.screen, "home")
        self.assertEqual(self.request("/api/ping")[0], 200)

    def test_each_bat_opens_its_own_screen(self):
        for bat, screen in [("INSTALL.bat", "install"), ("RUN.bat", "features"), ("UNINSTALL.bat", "uninstall")]:
            self.edge_log.unlink(missing_ok=True)
            self.open_window(command=self.double_click(bat))
            self.assertEqual(self.screen, screen, bat)
            self.stop_server()
        self.assertEqual(calls(self.log), [], "nothing may run just by opening the window")

    def test_a_console_item_opens_run_bat_from_an_awkward_path(self):
        seen = self.tmp / "console.txt"
        (self.kit / "RUN.bat").write_text(f'@echo off\r\necho %~1 %~2>"{seen}"\r\n', encoding="mbcs", newline="")
        self.open_window()
        self.assertEqual(self.request("/api/console", {"item": "13"})[0], 200)
        for _ in range(50):
            if seen.exists() and seen.read_text(encoding="mbcs").strip(): break
            time.sleep(0.2)
        self.assertEqual(seen.read_text(encoding="mbcs").strip(), "--menu 13")

    def test_closing_the_window_ends_the_server_and_cleans_up(self):
        self.open_window()
        self.assertEqual(len(self.workdirs()), 1)
        self.request("/api/bye", {})
        for _ in range(100):
            if not self.workdirs(): return
            time.sleep(0.2)
        self.fail("server did not exit")

    def test_no_browser_means_console_fallback(self):
        self.env.pop("FAKE_BROWSER")
        self.assertEqual(self.launch(), 1)
        self.assertEqual(self.workdirs(), [])

class WindowNeverLoads(Base):
    def test_a_browser_that_shows_nothing_falls_back_to_the_console(self):
        self.env["FAKE_EDGE_MUTE"] = "1"
        self.assertEqual(self.launch(), 1, "launch.ps1 reported a window that never loaded")
        for _ in range(100):
            if not self.workdirs():
                break
            time.sleep(0.1)
        self.assertEqual(self.workdirs(), [], "the server should stop and clean up")

if __name__ == "__main__":
    unittest.main()
