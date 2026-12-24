"""Window screen, in a headless browser with a made-up server. Run: python -m unittest discover -s tests -p test_ui.py"""
import copy, json, unittest
from pathlib import Path
from urllib.parse import urlparse
from playwright.sync_api import sync_playwright, expect

PAGE = Path(__file__).resolve().parent.parent / "lib" / "dashboard" / "index.html"
ORIGIN = "http://127.0.0.1:1"
CSP = ("default-src 'none'; script-src 'nonce-n0nce'; style-src 'unsafe-inline'; img-src data:; "
       "connect-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'")
FOLDER = "D:\\내 앱 (1) & go!"

INFO = {"node": "v22.0.0", "rw": {"found": True, "runs": True, "version": "5.15.0", "path": "C:\\npm\\railway.cmd", "method": "npm", "others": []},
        "folder": {"path": FOLDER, "reason": ""}, "running": False, "screen": "home"}
ACCOUNT = {"login": "in", "who": "Tester", "link": "linked", "project": "demo-project", "workspaces": [{"id": "ws-1", "name": "Mine"}]}
MISSING = {"found": False, "runs": False, "version": None, "path": None, "method": None, "others": []}

def setUpModule():
    global PW, BROWSER
    PW = sync_playwright().start()
    BROWSER = PW.chromium.launch()

def tearDownModule():
    BROWSER.close()
    PW.stop()

class Ui(unittest.TestCase):
    def setUp(self):
        self.info, self.account = copy.deepcopy(INFO), copy.deepcopy(ACCOUNT)
        self.runs, self.posts, self.errors = [], [], []
        self.log_text, self.rc, self.after_run, self.offline = "", 0, None, False
        self.info_status, self.pick_reply = 200, ({"path": None, "reason": "cancel"}, 200)
        self.context = BROWSER.new_context(viewport={"width": 1200, "height": 900})
        self.addCleanup(self.context.close)
        self.page = self.context.new_page()
        self.page.on("console", lambda m: m.type == "error" and self.errors.append(m.text))
        self.page.on("pageerror", lambda e: self.errors.append(str(e)))
        self.page.route("**/*", self.serve)

    def serve(self, route):
        url = urlparse(route.request.url)
        def reply(obj, status=200):
            route.fulfill(status=status, content_type="application/json", body=json.dumps(obj))
        if url.path == "/":
            html = PAGE.read_text(encoding="utf-8").replace("__KIT_TOKEN__", "t0ken").replace("__KIT_NONCE__", "n0nce")
            return route.fulfill(status=200, content_type="text/html; charset=utf-8", body=html, headers={"Content-Security-Policy": CSP})
        if self.offline: return route.abort()
        if url.path == "/api/info": return reply(self.info, self.info_status)
        if url.path == "/api/account": return reply(self.account)
        if url.path == "/api/log":
            start = int(dict(p.split("=") for p in url.query.split("&") if p).get("from", 0))
            data = self.log_text.encode("utf-8")
            return reply({"off": len(data), "text": data[start:].decode("utf-8"), "running": self.rc is None, "rc": self.rc})
        body = route.request.post_data_json if route.request.post_data else {}
        self.posts.append((url.path, body))
        if url.path == "/api/run":
            self.runs.append(body)
            if self.after_run: self.after_run(body["act"])
        if url.path == "/api/pick-folder": return reply(*self.pick_reply)
        return reply({"ok": True, "path": None, "reason": "cancel"})

    def open(self, screen="home", width=1200):
        self.page.set_viewport_size({"width": width, "height": 900})
        self.page.goto(f"{ORIGIN}/?k=t0ken&s={screen}")

    def acts(self):
        self.page.wait_for_timeout(400)
        return [r["act"] for r in self.runs]

    def has(self, selector, text):
        expect(self.page.locator(selector)).to_contain_text(text)

    def test_logged_out_shows_one_login_button_and_starts_nothing(self):
        self.account.update(login="out", link="unknown", project="")
        self.open()
        self.has("#next", "로그인")
        self.assertEqual(self.acts(), [])
        self.page.click("#next")
        self.assertEqual(self.acts(), ["login"])

    def test_a_state_that_cannot_be_read_is_explained(self):
        self.info, self.info_status = {"err": "server"}, 500
        self.open()
        self.has("#notice", "상태를 읽지 못했어요")

    def test_a_folder_that_was_not_saved_is_explained(self):
        self.info["folder"] = {"path": None, "reason": "missing"}; self.account.update(link="unknown", project="")
        for reply, words in ((({"path": "D:\\x", "reason": "save-failed"}, 200), "저장하지 못했어요"),
                             (({"err": "server"}, 500), "폴더를 정하지 못했어요")):
            self.pick_reply = reply
            self.open()
            self.page.click("#next")
            self.has("#notice", words)

    def test_next_step_follows_the_state(self):
        self.info["folder"] = {"path": None, "reason": "missing"}; self.account.update(link="unknown", project="")
        self.open()
        self.has("#next", "앱 폴더 고르기")
        expect(self.page.locator("#view-home [data-do=pick]")).to_be_hidden()   # not two buttons for one thing
        self.page.click("#next")
        self.page.wait_for_timeout(300)
        self.assertIn("/api/pick-folder", [p for p, _ in self.posts])

    def test_kit_inside_app_folder_is_explained(self):
        self.info["folder"] = {"path": "D:\\app", "reason": "contains-kit"}
        self.open()
        self.has("#view-home", "키트 폴더를 앱 폴더 밖으로 옮겨 주세요")
        self.has("#next", "앱 폴더 고르기")

    def test_linked_project_deploys_in_one_click_with_folder_and_project_shown(self):
        self.open()
        self.has("#next", "배포하기")
        self.has("#next-note", FOLDER)
        self.has("#next-note", "demo-project")
        self.assertEqual(self.acts(), [])
        self.log_text = "Deploy complete\n"
        self.page.click("#next")
        self.assertEqual(self.acts(), ["deploy"])
        self.assertEqual(self.runs[0].get("confirm"), True)
        self.has("#result", "올렸어요")
        self.has("#log", "Deploy complete")

    def test_no_project_offers_new_project_and_asks_workspace_only_when_several(self):
        self.account.update(link="none", project="")
        self.open()
        self.has("#next", "새 프로젝트를 만들어 배포")
        self.page.click("#next")
        self.assertEqual(self.acts(), ["deploy-new"])
        self.runs.clear()
        self.account["workspaces"] = [{"id": "ws-1", "name": "Mine"}, {"id": "ws-2", "name": "Team"}]
        self.open()
        expect(self.page.locator("#next")).to_be_disabled()
        self.page.select_option("#workspace", "ws-2")
        self.page.click("#next")
        self.assertEqual(self.acts(), ["deploy-new"])
        self.assertEqual(self.runs[0].get("workspace"), "ws-2")

    def test_unknown_state_says_so_and_offers_no_deploy(self):
        self.account.update(login="unknown", link="unknown", project="")
        self.open()
        self.has("#card-login", "확인 못 함")
        self.has("#card-link", "확인 못 함")
        self.has("#next", "다시 확인")
        self.page.click("#next")
        self.assertEqual(self.acts(), [])
        self.page.click("[data-view=deploy]")
        expect(self.page.locator("#deploy-go")).to_be_hidden()

    def test_public_address_is_made_only_by_its_own_button(self):
        self.log_text = '{"domains":[{"domain":"old.up.railway.app"}]}\n'
        self.open()
        self.page.click("[data-view=domain]")
        self.has("#view-domain", "누구나 접속할 수 있는 주소가 생깁니다")
        self.has("#domains", "old.up.railway.app")
        self.assertEqual(self.acts(), ["domain-list"])
        expect(self.page.locator("#log")).to_be_hidden()   # the raw answer is not for people once it is understood
        self.log_text = '{\n  "domain": "https://new.up.railway.app"\n}\n'
        self.page.click("#domain-create")
        self.assertEqual(self.acts(), ["domain-list", "domain-create"])
        self.assertEqual(self.runs[1].get("confirm"), True)
        self.has("#domains", "new.up.railway.app")

    def test_not_installed_starts_install_and_a_quiet_failure_is_reported(self):
        self.info["rw"] = MISSING
        self.open()
        self.assertEqual(self.acts(), ["install"])
        self.has("#result", "설치하지 못했습니다")

    def test_after_install_the_login_starts_by_itself(self):
        self.info["rw"] = MISSING
        self.account.update(login="out", link="unknown", project="")
        self.after_run = lambda act: act == "install" and self.info.update(rw=copy.deepcopy(INFO["rw"]))
        self.open("install")
        self.log_text = "https://railway.com/oauth/x\n"
        self.page.wait_for_timeout(1500)
        self.assertEqual(self.acts(), ["install", "login"])

    def test_install_screen_checks_for_updates_and_names_the_result(self):
        for rc, text, label in [(0, "  [OK] 이미 최신 버전입니다: 5\n", "이미 최신"), (0, "  [OK] 업데이트했습니다: 4 -> 5\n", "업데이트됨"),
                                (1, "  [실패] 업데이트하지 못했습니다.\n", "실패"), (2, "  [확인 못 함] 최신인지 확인 못 함\n", "최신인지 확인 못 함")]:
            self.runs.clear(); self.rc, self.log_text = rc, text
            self.open("install")
            self.assertEqual(self.acts(), ["update"])
            self.has("#result", label)

    def test_a_run_already_going_is_followed_not_restarted(self):
        self.info["running"], self.rc, self.log_text = True, None, "working\n"
        self.open("install")
        self.has("#log", "working")
        self.assertEqual(self.acts(), [])

    def test_output_is_text_not_markup(self):
        self.log_text = "<img src=x onerror=alert(1)>\n"
        self.open()
        self.page.click("[data-view=logs]")
        self.has("#log", "<img src=x onerror=alert(1)>")
        self.assertEqual(self.page.locator("#log img").count(), 0)

    def test_uninstall_needs_one_more_click(self):
        self.after_run = lambda act: self.info.update(rw=MISSING)
        self.open("uninstall")
        expect(self.page.locator("#view-uninstall")).to_be_visible()
        self.page.click("#uninstall-go")
        self.assertEqual(self.acts(), [])
        self.page.click("#uninstall-yes")
        self.assertEqual(self.acts(), ["uninstall"])
        self.assertEqual(self.runs[0].get("confirm"), True)
        self.has("#result", "제거했어요")

    def test_every_menu_item_is_offered_and_opens_the_console_there(self):
        self.open("features")
        expect(self.page.locator("#view-features button[data-item]")).to_have_count(30)
        self.page.click("button[data-item='27']")
        self.page.wait_for_timeout(300)
        self.assertIn(("/api/console", {"item": "27"}), self.posts)

    def test_lost_server_is_said_plainly(self):
        self.offline = True
        self.open()
        self.has("#notice", "연결이 끊겼")

    def test_no_sideways_scroll_and_no_errors(self):
        self.info["folder"]["path"] = "D:\\" + "아주긴폴더이름" * 12
        self.info["rw"]["path"] = "C:\\" + "verylongdirectory" * 8 + "\\railway.cmd"
        self.log_text = "x" * 500 + "\n"
        for width in (400, 760, 1200):
            self.open(width=width)
            for view in ("home", "install", "deploy", "logs", "domain", "features", "uninstall", "help"):
                self.page.click(f"nav [data-view={view}]")
                self.page.wait_for_timeout(150)
                over = self.page.evaluate("document.documentElement.scrollWidth - document.documentElement.clientWidth")
                self.assertLessEqual(over, 0, f"{view} at {width}")
        self.assertEqual(self.errors, [])

if __name__ == "__main__":
    unittest.main()
