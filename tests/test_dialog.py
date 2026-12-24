"""The real folder dialog must stay above other windows. It flashes on screen, so it only runs on request:
    set RWKIT_GUI_TESTS=1 && python -m unittest discover -s tests -p test_dialog.py
"""
import ctypes, os, subprocess, time, unittest
from ctypes import wintypes
from pathlib import Path

COMMON = Path(__file__).resolve().parent.parent / "lib" / "rw-common.ps1"
user32 = ctypes.windll.user32
GWL_EXSTYLE, WS_EX_TOPMOST, WM_CLOSE = -20, 0x8, 0x10


def dialogs_of(pid):
    found = []

    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def each(hwnd, _):
        owner, name = wintypes.DWORD(), ctypes.create_unicode_buffer(64)
        user32.GetWindowThreadProcessId(hwnd, ctypes.byref(owner))
        user32.GetClassNameW(hwnd, name, 64)
        if owner.value == pid and name.value == "#32770" and user32.IsWindowVisible(hwnd):
            found.append(hwnd)
        return True

    user32.EnumWindows(each, 0)
    return found


@unittest.skipUnless(os.environ.get("RWKIT_GUI_TESTS"), "shows a real dialog; set RWKIT_GUI_TESTS=1")
class FolderDialog(unittest.TestCase):
    def test_first_dialog_of_a_hidden_process_is_topmost(self):
        # The dashboard server is started hidden, which Windows applies to the first window the process shows.
        hidden = subprocess.STARTUPINFO()
        hidden.dwFlags |= subprocess.STARTF_USESHOWWINDOW
        hidden.wShowWindow = 0  # SW_HIDE
        command = f". '{COMMON}'; $null = Select-AppFolder ''"
        child = subprocess.Popen(["powershell", "-NoProfile", "-STA", "-ExecutionPolicy", "Bypass", "-Command", command],
                                 startupinfo=hidden, creationflags=subprocess.CREATE_NEW_CONSOLE)
        self.addCleanup(lambda: child.poll() is None and child.kill())
        deadline = time.time() + 30
        while not dialogs_of(child.pid):
            self.assertLess(time.time(), deadline, "the folder dialog never appeared")
            time.sleep(0.2)
        time.sleep(0.7)
        dialog = dialogs_of(child.pid)[0]
        topmost = bool(user32.GetWindowLongW(dialog, GWL_EXSTYLE) & WS_EX_TOPMOST)
        user32.PostMessageW(dialog, WM_CLOSE, 0, 0)
        child.wait(20)
        self.assertTrue(topmost, "the folder dialog can end up behind the dashboard window")


if __name__ == "__main__":
    unittest.main()
