#!/usr/bin/env python3
"""Online check: signing keys, software sources and GNOME extensions still exist and match."""
import concurrent.futures as cf
import json
import re
import subprocess
import sys
import tempfile
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GNOME = "50"
apps = re.sub(r"\\\n\s*", "", (ROOT / "modules/apps.sh").read_text())
apps = apps.replace('"$(. /etc/os-release && echo "$VERSION_CODENAME")"', "resolute")
repos = re.findall(r"^\s+add_repo (\S+) (\S+) (\S+) (\S+) (\S+) ([0-9A-F]{40}) (\S+)", apps, re.M)
uuids = re.findall(r"echo (\S+@\S+) ;;", (ROOT / "modules/gnome.sh").read_text())


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "curl/8"})
    return urllib.request.urlopen(req, timeout=20).read()


def repo(r):
    name, url, suite, _, key_url, want, _ = r
    get(f"{url.rstrip('/')}/dists/{suite}/InRelease")
    with tempfile.TemporaryDirectory() as d:
        out = subprocess.run(["gpg", "--homedir", d, "--show-keys", "--with-colons"],
                             input=get(key_url), capture_output=True).stdout.decode()
    rows = [x.split(":") for x in out.splitlines()]
    got = [rows[i + 1][9] for i, x in enumerate(rows) if x[0] == "pub"]
    return f"source {name}", got == [want]


def ext(u):
    info = json.loads(get(f"https://extensions.gnome.org/extension-info/?uuid={u}&shell_version={GNOME}"))
    return f"extension {u}", bool(info.get("download_url"))


def safe(job):
    fn, arg = job
    try:
        return fn(arg)
    except Exception as e:  # any failure means the source is not usable
        return f"{arg} ({e})", False


assert len(repos) == 5 and len(uuids) == 8, (len(repos), len(uuids))
with cf.ThreadPoolExecutor(8) as pool:
    results = list(pool.map(safe, [(repo, r) for r in repos] + [(ext, u) for u in uuids]))
for name, good in results:
    print("ok  " if good else "FAIL", name)
sys.exit(not all(g for _, g in results))
