"""Stand-in for railway / npm. Records every call; behaviour is driven by files in FAKE_STATE."""
import json, os, sys, time

tool, args = sys.argv[1], sys.argv[2:]
state = os.environ["FAKE_STATE"]
def flag(name): return os.path.join(state, name)
def read(name, default=""):
    try:
        with open(flag(name), encoding="utf-8") as f: return f.read().strip()
    except OSError: return default

with open(os.environ["FAKE_LOG"], "a", encoding="utf-8") as f:
    f.write(json.dumps({"tool": tool, "args": args, "cwd": os.getcwd()}) + "\n")

def out(s):
    sys.stdout.buffer.write((s + "\n").encode("utf-8"))
    sys.stdout.flush()   # the real CLI prints line by line, also into a file
if tool == "npm":
    if args[:1] == ["-v"]: out("10.0.0")
    elif args[:2] == ["config", "get"]: out(os.path.dirname(os.environ["FAKE_STATE"]))
    elif args[:1] == ["install"] and "--no-audit" in args:
        if os.path.exists(flag("broken")): os.remove(flag("broken"))
    elif args[:1] == ["uninstall"]:
        shim = os.path.join(os.environ["APPDATA"], "npm", "railway.cmd")
        if os.path.exists(shim): os.remove(shim)
    sys.exit(0)

if args[:1] == ["--version"]:
    if os.path.exists(flag("broken")): sys.exit(1)
    out("railway " + read("version", "5.0.0")); sys.exit(0)
if args[:1] == ["whoami"]:
    time.sleep(float(read("whoami_sleep", "0")))
    if os.path.exists(flag("expired")):
        sys.stderr.write("Error: Not authenticated\n"); sys.exit(1)
    if os.path.exists(flag("logged_out")):
        sys.stderr.write("Unauthorized. Please login with `railway login`\n"); sys.exit(1)
    spaces = [{"id": "ws-1", "name": "Mine"}]
    if os.path.exists(flag("two_workspaces")): spaces.append({"id": "ws-2", "name": "Team"})
    out(json.dumps({"name": "Tester", "email": "tester@example.invalid", "workspaces": spaces})); sys.exit(0)
if args[:1] == ["status"]:
    if os.path.exists(flag("offline")):
        sys.stderr.write("error sending request for url\n"); sys.exit(1)
    if os.path.exists(flag("unlinked")):
        sys.stderr.write("No linked project found. Run railway link to connect to a project\n"); sys.exit(1)
    out(json.dumps({"name": "demo-project"})); sys.exit(0)
if args[:1] == ["up"]:
    out("\x1b[32mIndexing\x1b[0m done"); out("<img src=x onerror=alert(1)>"); out("Deploy complete"); sys.exit(0)
if args[:1] == ["login"]:
    out("  Opening your browser to sign in"); out("    https://railway.com/oauth/auth?x=1")
    time.sleep(float(read("login_sleep", "0"))); sys.exit(0)
out("ok " + " ".join(args))
