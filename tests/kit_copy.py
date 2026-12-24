"""Copy the kit into a temp folder, cut off from the real PC: fake tools, fake profile, test registry key."""
import json, os, shutil, sys, time, winreg
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FAKE = Path(__file__).resolve().parent / "fakes" / "fake_tool.py"
TEST_KEY = "Software\\RailwayKitTest%d" % os.getpid()
BATS = ["시작하기.bat", "INSTALL.bat", "RUN.bat", "UNINSTALL.bat"]

def remove_tree(path):
    """A child that is still exiting can hold the folder for a moment, so try again before giving up."""
    for _ in range(50):
        shutil.rmtree(path, True)
        if not Path(path).exists():
            return
        time.sleep(0.2)
    print("could not remove test folder:", path)

def real_user_path():
    with winreg.OpenKey(winreg.HKEY_CURRENT_USER, "Environment") as k:
        try: return winreg.QueryValueEx(k, "Path")
        except OSError: return None

def set_test_path(value):
    with winreg.CreateKey(winreg.HKEY_CURRENT_USER, TEST_KEY) as k:
        winreg.SetValueEx(k, "Path", 0, winreg.REG_EXPAND_SZ, value)

def get_test_path():
    with winreg.OpenKey(winreg.HKEY_CURRENT_USER, TEST_KEY) as k:
        return winreg.QueryValueEx(k, "Path")

def _must_replace(text, old, new, where):
    if old not in text:
        raise AssertionError(f"isolation failed: {old!r} not found in {where}")
    return text.replace(old, new)

def _neutralise_bat(path):
    """Legacy scripts that would write the real PATH or download, and RUN.bat's real-PATH re-read."""
    lines = path.read_bytes().decode("latin-1").split("\r\n")
    for i, line in enumerate(lines):
        low = line.lower()
        if low.lstrip().startswith("powershell") and ("railway_pathadd.ps1" in low or "railway_pathremove.ps1" in low or "railway_bininst.ps1" in low):
            lines[i] = 'echo LEGACY_SCRIPT_BLOCKED>>"%FAKE_LOG%.legacy"'
        if low.startswith("chcp "):
            lines[i] = line + " <nul"   # chcp eats a line of redirected input; a real keyboard is unaffected
        if low.startswith("if defined user_path set"):
            lines[i] = "REM user PATH re-read disabled for tests"
    if path.name == "RUN.bat":
        # choice and pause read redirected input unlike a keyboard does, so a test can ask for "one item, then stop"
        at = [i for i, l in enumerate(lines) if l == "goto :MAIN_MENU" and lines[i - 1].startswith("if defined IN_APP")]
        if len(at) != 1:
            raise AssertionError("isolation failed: the return-to-menu line of RUN.bat was not found")
        lines.insert(at[0], "if defined RWKIT_ONE_SHOT exit /b 0")
    path.write_bytes("\r\n".join(lines).encode("latin-1"))

def make_copy(tmp, kit_name="kit", railway=True):
    tmp = Path(tmp)
    kit = tmp / kit_name
    kit.mkdir(parents=True)
    for name in BATS:
        shutil.copy(ROOT / name, kit / name)
        _neutralise_bat(kit / name)
    shutil.copytree(ROOT / "lib", kit / "lib")
    for p in (kit / "lib").rglob("*.bak*"):
        p.unlink()

    common = kit / "lib" / "rw-common.ps1"
    s = common.read_text(encoding="utf-8-sig")
    s = _must_replace(s, "[string]$SubKey = 'Environment'", f"[string]$SubKey = '{TEST_KEY}'", common)
    if "function Find-KitBrowser" not in s:
        raise AssertionError("isolation failed: the real browser lookup could not be replaced")
    s += ("\nfunction Find-KitBrowser { if ($env:FAKE_BROWSER -and (Test-Path -LiteralPath $env:FAKE_BROWSER)) { return $env:FAKE_BROWSER }; return $null }\n")
    s += ("\nfunction Get-RegistryPathText([string]$Scope) { return '' }\n"
          "function Select-AppFolder([string]$Initial) { if ($env:FAKE_PICK) { return $env:FAKE_PICK }; return $null }\n"
          "function Get-LatestRelease { if ($env:FAKE_LATEST) { return @{ version = $env:FAKE_LATEST; url = ''; sha256 = '' } }; return $null }\n")
    common.write_text(s, encoding="utf-8-sig")

    for d in ["local", "roaming/npm", "home", "temp", "state"]:
        (tmp / d).mkdir(parents=True, exist_ok=True)
    log = tmp / "calls.log"
    npm_dir = tmp / "roaming" / "npm"
    for tool in (["railway", "npm"] if railway else ["npm"]):
        (npm_dir / f"{tool}.cmd").write_text(f'@"{sys.executable}" -I "{FAKE}" {tool} %*\r\n@exit /b %ERRORLEVEL%\r\n', encoding="mbcs", newline="")
    sysroot = os.environ["SystemRoot"]
    env = dict(os.environ)
    env.update({
        "PATH": os.pathsep.join([str(npm_dir), sysroot + r"\System32", sysroot, sysroot + r"\System32\WindowsPowerShell\v1.0"]),
        "LOCALAPPDATA": str(tmp / "local"), "APPDATA": str(tmp / "roaming"), "USERPROFILE": str(tmp / "home"),
        "TEMP": str(tmp / "temp"), "TMP": str(tmp / "temp"),
        "FAKE_STATE": str(tmp / "state"), "FAKE_LOG": str(log),
    })
    env.pop("FAKE_LATEST", None)
    env.pop("FAKE_PICK", None)
    env.pop("FAKE_BROWSER", None)
    env.pop("RWKIT_ONE_SHOT", None)
    set_test_path(r"%USERPROFILE%\keep;C:\tools")
    return kit, env, log

def calls(log, tool=None):
    if not Path(log).exists(): return []
    rows = [json.loads(l) for l in Path(log).read_text(encoding="utf-8").splitlines() if l]
    return [r for r in rows if tool is None or r["tool"] == tool]
