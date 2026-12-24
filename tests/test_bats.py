"""Console entry points. Run: python -m unittest discover -s tests -p test_bats.py"""
import json, os, re, subprocess, tempfile, unittest, winreg
from pathlib import Path
from kit_copy import BATS, make_copy, calls, real_user_path, set_test_path, get_test_path, TEST_KEY, remove_tree

def setUpModule():
    global REAL_PATH
    REAL_PATH = real_user_path()

def tearDownModule():
    try: winreg.DeleteKey(winreg.HKEY_CURRENT_USER, TEST_KEY)
    except OSError: pass
    assert real_user_path() == REAL_PATH, "the REAL user PATH changed during the tests"

class Base(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="rwkit-"))
        self.addCleanup(remove_tree, self.tmp)
        self.kit, self.env, self.log = make_copy(self.tmp)

    def state(self, name, value=""):
        (self.tmp / "state" / name).write_text(value, encoding="utf-8")

    def run_bat(self, name, *args, stdin=None, timeout=40):
        answers = self.tmp / "stdin.txt"
        answers.write_bytes(stdin or b"")
        log = self.tmp / "out.txt"
        with open(answers, "rb") as feed, open(log, "wb") as out:
            p = subprocess.Popen(["cmd", "/d", "/c", str(self.kit / name), *args], env=self.env, cwd=str(self.kit),
                                 stdin=feed, stdout=out, stderr=out)
            try:
                p.wait(timeout)
            except subprocess.TimeoutExpired:
                subprocess.run(["taskkill", "/T", "/F", "/PID", str(p.pid)], capture_output=True)
                self.fail(f"{name} {args} did not finish in {timeout}s: " + log.read_bytes()[-600:].decode("cp949", "replace"))
        return p.returncode, log.read_bytes().decode("cp949", "replace")

    def cli(self, *args):
        p = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(self.kit / "lib" / "rw-cli.ps1"), *args],
                           env=self.env, stdin=subprocess.DEVNULL, capture_output=True, timeout=60)
        return p.returncode, p.stdout.decode("cp949", "replace").strip()

    def argv(self, tool):
        return [" ".join(c["args"]) for c in calls(self.log, tool)]

class OddKitFolderName(unittest.TestCase):
    """cmd reads ! ^ & specially. A kit kept in a folder named with them must still work, and never claim a false success."""
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="rwkit-"))
        self.addCleanup(remove_tree, self.tmp)
        self.kit, self.env, self.log = make_copy(self.tmp, "tools! ^v2 &x")
        self.app = self.tmp / "app"
        self.app.mkdir()
        data = self.tmp / "local" / "RailwayOneClickKit"
        data.mkdir(parents=True)
        self.settings = data / "settings.json"
        self.settings.write_text(json.dumps({"appFolder": str(self.app)}), encoding="utf-8")

    def bat(self, name, args):
        p = subprocess.run(f'cmd /d /s /c ""{self.kit / name}" {args}"', env=dict(self.env, RWKIT_ONE_SHOT="1"), cwd=str(self.kit),
                           stdin=subprocess.DEVNULL, capture_output=True, timeout=90, check=False)
        return p.returncode, (p.stdout + p.stderr).decode("cp949", "replace")

    def first_args(self, tool):
        return [c["args"][0] for c in calls(self.log, tool) if c["args"]]

    def test_install_reaches_the_installed_program(self):
        self.env["FAKE_LATEST"] = "5.0.0"   # "already newest": exit code 0 without any network
        rc, out = self.bat("INSTALL.bat", "--gui")
        self.assertEqual(rc, 0, out[-600:])
        self.assertIn("--version", self.first_args("railway"), out[-600:])

    def test_menu_item_runs(self):
        rc, out = self.bat("RUN.bat", "--menu 11")
        self.assertIn("status", self.first_args("railway"), out[-600:])

    def test_uninstall_really_cleans_up(self):
        binary = self.tmp / "local" / "Programs" / "Railway"
        binary.mkdir(parents=True)
        set_test_path(r"%USERPROFILE%\keep;" + str(binary))
        rc, out = self.bat("UNINSTALL.bat", "--gui")
        self.assertEqual(get_test_path()[0], r"%USERPROFILE%\keep", out[-900:])
        self.assertFalse(self.settings.exists(), out[-900:])

class InstallGui(Base):
    def test_already_latest_says_so_and_never_calls_railway_upgrade(self):
        self.state("version", "6.0.0"); self.env["FAKE_LATEST"] = "6.0.0"
        rc, out = self.run_bat("INSTALL.bat", "--gui")
        self.assertEqual(rc, 0, out)
        self.assertIn("이미 최신", out)
        self.assertNotIn("upgrade", self.argv("railway"))
        self.assertFalse([a for a in self.argv("npm") if a.startswith("install")])

    def test_failed_update_reports_failure_and_does_not_reinstall(self):
        self.state("version", "5.0.0"); self.env["FAKE_LATEST"] = "6.0.0"
        rc, out = self.run_bat("INSTALL.bat", "--gui")
        self.assertEqual(rc, 1, out)
        self.assertIn("업데이트하지 못했습니다", out)
        self.assertEqual([a for a in self.argv("npm") if a.startswith("install")], ["install -g @railway/cli@latest"])

    def test_broken_install_is_reinstalled_and_path_keeps_variables(self):
        self.state("broken"); self.env["FAKE_LATEST"] = "6.0.0"
        rc, out = self.run_bat("INSTALL.bat", "--gui")
        self.assertIn("install -g @railway/cli --no-audit --no-fund", self.argv("npm"), out)
        value, kind = get_test_path()
        self.assertEqual(kind, winreg.REG_EXPAND_SZ)
        self.assertEqual(value, r"%USERPROFILE%\keep;C:\tools;" + str(self.tmp / "roaming" / "npm"))

class UninstallGui(Base):
    def test_runs_without_questions_and_forgets_the_app_folder(self):
        data = self.tmp / "local" / "RailwayOneClickKit"
        data.mkdir(parents=True)
        (data / "settings.json").write_text(json.dumps({"appFolder": str(self.tmp)}), encoding="utf-8")
        binary = str(self.tmp / "local" / "Programs" / "Railway")
        os.makedirs(binary)
        set_test_path(r"%USERPROFILE%\keep;" + binary)
        rc, out = self.run_bat("UNINSTALL.bat", "--gui")
        self.assertEqual(rc, 0, out)
        self.assertIn("logout", self.argv("railway"))
        self.assertIn("uninstall -g @railway/cli", self.argv("npm"))
        self.assertFalse((data / "settings.json").exists())
        self.assertEqual(get_test_path()[0], r"%USERPROFILE%\keep")
        self.assertTrue(list((data / "backup").iterdir()))

    def test_without_gui_still_asks_before_removing(self):
        rc, out = self.run_bat("UNINSTALL.bat", "--classic", stdin=b"2\r\n")
        self.assertIn("취소", out)
        self.assertNotIn("logout", self.argv("railway"))

class UninstallNothingThere(Base):
    def test_the_window_path_still_forgets_the_app_folder(self):
        npm = self.tmp / "roaming" / "npm"
        (npm / "railway.cmd").unlink()
        (npm / "npm.cmd").write_text("@exit /b 1\r\n", encoding="ascii", newline="")   # npm has no such package
        data = self.tmp / "local" / "RailwayOneClickKit"
        data.mkdir(parents=True)
        (data / "settings.json").write_text(json.dumps({"appFolder": str(self.tmp)}), encoding="utf-8")
        rc, out = self.run_bat("UNINSTALL.bat", "--gui")
        self.assertIn("Nothing to remove", out)
        self.assertFalse((data / "settings.json").exists(), out[-800:])

    def test_the_closing_note_does_not_say_links_are_kept(self):
        rc, out = self.run_bat("UNINSTALL.bat", "--gui")
        self.assertNotIn("연결정보도 그대로", out)

class UninstallConsole(Base):
    def test_the_1_key_is_enough_to_proceed(self):
        rc, out = self.run_bat("UNINSTALL.bat", "--classic", stdin=b"1\r\n")
        self.assertIn("logout", self.argv("railway"), out)
        self.assertNotIn("DELETE", out)

    def test_no_input_at_all_cancels(self):
        rc, out = self.run_bat("UNINSTALL.bat", "--classic")
        self.assertIn("취소", out)
        self.assertNotIn("logout", self.argv("railway"))

class MenuBase(Base):
    APP = "내 앱 (1) & go!"

    def setUp(self):
        super().setUp()
        self.app = self.tmp / self.APP
        self.app.mkdir()

    def remember(self, folder):
        data = self.tmp / "local" / "RailwayOneClickKit"
        data.mkdir(parents=True, exist_ok=True)
        (data / "settings.json").write_text(json.dumps({"appFolder": str(folder)}), encoding="utf-8")

    def menu(self, item, *answers):
        self.env["RWKIT_ONE_SHOT"] = "1"
        feed = "".join(a + "\r\n" for a in answers).encode("ascii")
        return self.run_bat("RUN.bat", "--menu", item, stdin=feed)

    def rows(self, command):
        return [c for c in calls(self.log, "railway") if c["args"] and c["args"][0] == command]

class RunMenu(MenuBase):
    def test_the_menu_comes_back_and_the_next_item_uses_the_app_folder_too(self):
        self.remember(self.app)
        # "x" is the any-key press; then item 11 again from the menu, any key, quit
        rc, out = self.run_bat("RUN.bat", "--menu", "11", stdin=b"x11\r\nx0\r\n")
        rows = self.rows("status")
        self.assertEqual((rc, len(rows)), (0, 2), out[-1500:])
        for row in rows:
            self.assert_in_app(row)

    def assert_in_app(self, row):
        self.assertEqual(os.path.normcase(row["cwd"]), os.path.normcase(str(self.app)))

    def test_deploy_runs_in_the_app_folder_after_one_key(self):
        self.remember(self.app)
        rc, out = self.menu("13", "1")
        rows = self.rows("up")
        self.assertEqual([r["args"] for r in rows], [["up", ".", "--path-as-root"]], out)
        self.assert_in_app(rows[0])

    def test_deploy_cancelled_with_the_2_key(self):
        self.remember(self.app)
        self.menu("13", "2")
        self.assertEqual(self.rows("up"), [])

    def test_project_items_use_the_app_folder(self):
        self.remember(self.app)
        for item, command in [("init", "init"), ("link", "link"), ("9", "unlink"), ("11", "status"), ("24", "variables")]:
            self.menu(item)
            self.assertTrue(self.rows(command), command)
            self.assert_in_app(self.rows(command)[-1])

    def test_redeploy_asks_nothing(self):
        self.remember(self.app)
        self.menu("14")
        self.assertEqual([r["args"] for r in self.rows("redeploy")], [["redeploy", "-y"]])

    def test_take_down_needs_the_1_key(self):
        self.remember(self.app)
        self.menu("15", "2")
        self.assertEqual(self.rows("down"), [])
        self.menu("15", "1")
        self.assertEqual([r["args"] for r in self.rows("down")], [["down", "-y"]])

    def test_public_address_only_after_the_1_key(self):
        self.remember(self.app)
        self.menu("26", "2")
        self.assertEqual([r["args"] for r in self.rows("domain")], [["domain", "list"]])
        self.menu("26", "1")
        self.assertEqual([r["args"] for r in self.rows("domain")][-1], ["domain"])

    def test_nothing_runs_without_an_app_folder(self):
        rc, out = self.menu("13", "1")
        self.assertEqual(self.rows("up"), [], out)

    def test_a_name_the_console_cannot_read_never_deploys_a_look_alike(self):
        real, twin = self.tmp / "caf\u00e9", self.tmp / "cafe"
        real.mkdir(); twin.mkdir()
        self.remember(real)
        rc, out = self.menu("13", "1")
        self.assertEqual([r["cwd"] for r in self.rows("up")], [], out[-1500:])

    def test_nothing_runs_when_the_app_folder_cannot_be_entered(self):
        stub = "Write-Output (Join-Path $env:TEMP 'no-such-folder-rwkit')\r\n"
        (self.kit / "lib" / "rw-cli.ps1").write_text(stub, encoding="ascii")
        rc, out = self.menu("13", "1")
        self.assertEqual([r["cwd"] for r in self.rows("up")], [], out[-1500:])

    def test_a_remembered_kit_folder_is_refused(self):
        self.remember(self.kit)
        self.menu("13", "1")
        self.assertEqual(self.rows("up"), [])

    def test_the_folder_picker_is_offered_when_nothing_is_saved(self):
        self.env["FAKE_PICK"] = str(self.app)
        self.menu("11")
        self.assert_in_app(self.rows("status")[0])

    def test_update_item_never_calls_railway_upgrade(self):
        self.state("version", "6.0.0"); self.env["FAKE_LATEST"] = "6.0.0"
        rc, out = self.menu("6")
        self.assertIn("이미 최신", out)
        self.assertNotIn("upgrade", self.argv("railway"))

class CtrlCAtAConfirmation(MenuBase):
    """choice reports 0 after Ctrl+C; only the 1 key may go on."""
    def setUp(self):
        super().setUp()
        folder = self.tmp / "choicebin"
        folder.mkdir()
        source = Path(__file__).resolve().parent / "fakes" / "choice.cs"
        subprocess.run(["powershell", "-NoProfile", "-Command",
                        f"Add-Type -Path '{source}' -OutputType ConsoleApplication -OutputAssembly '{folder / 'choice.exe'}'"],
                       check=True, capture_output=True, timeout=60)
        name = next(k for k in self.env if k.upper() == "PATH")
        self.env[name] = str(folder) + os.pathsep + self.env[name]
        self.remember(self.app)

    def test_deploy_take_down_and_address_are_cancelled(self):
        for item in ("13", "15", "26"):
            self.menu(item)
        self.assertEqual(self.rows("up") + self.rows("down"), [])
        self.assertEqual([r["args"] for r in self.rows("domain")], [["domain", "list"]])

    def test_uninstall_is_cancelled(self):
        rc, out = self.run_bat("UNINSTALL.bat", "--classic")
        self.assertNotIn("logout", self.argv("railway"), out[-800:])

class BatShape(unittest.TestCase):
    """The real files: CP949, CRLF, no BOM, and every jump target exists."""
    def test_every_bat_is_well_formed(self):
        root = Path(__file__).resolve().parent.parent
        for name in BATS:
            raw = (root / name).read_bytes()
            self.assertFalse(raw.startswith(b"\xef\xbb\xbf"), name)
            self.assertEqual(raw.count(b"\n"), raw.count(b"\r\n"), name + " has a bare LF")
            text = raw.decode("cp949" if name != "시작하기.bat" else "utf-8")
            labels = {m.lower() for m in re.findall(r"(?m)^:([A-Za-z0-9_]+)", text)}
            for target in re.findall(r"(?i)\b(?:goto|call)\s+:([A-Za-z0-9_]+)", text):
                self.assertIn(target.lower(), labels | {"eof"}, f"{name}: missing :{target}")
            for target in re.findall(r'set "ACT=([A-Za-z0-9_]+)"', text):
                self.assertIn(target.lower(), labels, f"{name}: missing :{target}")

class CliFolder(Base):
    def test_prints_the_saved_folder_with_korean_name(self):
        app = self.tmp / "내 앱 (1) & go!"
        app.mkdir()
        data = self.tmp / "local" / "RailwayOneClickKit"
        data.mkdir(parents=True)
        (data / "settings.json").write_text(json.dumps({"appFolder": str(app)}), encoding="utf-8")
        self.assertEqual(self.cli("folder"), (0, str(app)))

    def test_fails_when_nothing_is_saved(self):
        self.assertEqual(self.cli("folder")[0], 1)

if __name__ == "__main__":
    unittest.main()
