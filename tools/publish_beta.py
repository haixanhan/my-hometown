"""Publish a pre-tested signed candidate from the publisher's Windows PC."""
import argparse
import base64
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time
import urllib.request as http

ROOT = Path(__file__).resolve().parents[1]
REPO = "haixanhan/my-hometown"
PAGES = "https://haixanhan.github.io/my-hometown/"
BRANCH = "d10-landing"


def git(*args, **options):
    return subprocess.check_output(["git", *args], cwd=ROOT, **options).decode().strip()


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def payload(data):
    return json.loads(base64.b64decode(json.loads(data)[0]))


def digest(data):
    return hashlib.sha256(data).hexdigest()


def publish(folder, notes):
    os.chdir(ROOT)
    signed = (folder / "channel.json").read_bytes()
    meta = payload(signed)
    seq = int(meta["sequence"])
    tag = f"d{seq}-beta"
    name = f"PhoNhaMinh-D{seq}-Windows.zip"
    link = f"https://github.com/{REPO}/releases/download/{tag}/{name}"
    data = (folder / name).read_bytes()
    require(meta["url"] == link and digest(data) == meta["sha256"], "Check release ZIP and catalog")
    require(git("remote", "get-url", "origin") == f"https://github.com/{REPO}.git", "Check origin")
    require(not git("status", "--porcelain", "--untracked-files=no"), "Commit changes before release")
    require((ROOT / "landing/channel.json").read_bytes().strip() == signed.strip(), "Check landing feed")
    require(f"BẢN THỬ · D{seq} " in Path("scripts/main_menu.gd").read_text(encoding="utf8"), "Menu mismatch")
    subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "RemoteSigned", "-File",
                    "launcher/build.ps1", "-BuildOnly", "-UpgradeFolder", str(folder)], check=True)
    git("fetch", "origin", "main", BRANCH)
    head = git("rev-parse", "HEAD")
    require(head == git("rev-parse", "origin/main"), "Push main first")
    parent = git("rev-parse", "origin/" + BRANCH)
    old = payload(git("show", parent + ":channel.json"))
    require(old["sequence"] < seq or old == meta, "Non-increasing version")
    if old != meta:
        previous = git("log", "-1", "--format=%H", "HEAD", "--", "landing/channel.json")
        require(git("show", parent + ":index.html") == git("show", previous + "^:landing/index.html"),
                "Remote landing page changed independently")
    credentials = git("credential", "fill", input=f"protocol=https\nhost=github.com\npath={REPO}.git\n\n".encode(),
                      env=dict(os.environ, GIT_TERMINAL_PROMPT="0", GCM_INTERACTIVE="never"))
    token = dict(line.split("=", 1) for line in credentials.splitlines() if "=" in line)["password"]

    def api(path, body=None, method=None):
        binary = isinstance(body, bytes)
        host = "uploads.github.com" if binary else "api.github.com"
        headers = {"Authorization": "Bearer " + token, "User-Agent": "GocPhoNho-publisher",
                   "Content-Type": "application/zip" if binary else "application/json"}
        if not binary and body is not None:
            body = json.dumps(body).encode()
        request = http.Request(f"https://{host}/repos/{REPO}/releases" + path, body, headers, method=method)
        with http.urlopen(request, timeout=180) as response:
            return json.load(response)

    release = next((r for r in api("?per_page=100") if r["tag_name"] == tag), None)
    if release is None:
        body = f"{notes}\n\n[Tải ZIP Windows]({link})\n\nSHA-256\n\n" + meta["sha256"]
        release = api("", dict(tag_name=tag, target_commitish=head, name=f"Phố Nhà Mình · D{seq} beta",
                               draft=True, prerelease=True, body=body))
    require(release["target_commitish"] == head and release["prerelease"], "Tag already used")
    path = "/" + str(release["id"])
    asset = next((a for a in release["assets"] if a["name"] == name), None)
    if not asset:
        asset = api(path + "/assets?name=" + name, data)
    require(asset["state"] == "uploaded" and asset["digest"] == "sha256:" + meta["sha256"], "Asset mismatch")
    if release["draft"]:
        api(path, dict(draft=False, prerelease=True), "PATCH")
    with http.urlopen(link, timeout=180) as response:
        require(digest(response.read()) == meta["sha256"], "Public ZIP differs; channel unchanged")
    print("Verified", link, flush=True)
    if old != meta:
        with tempfile.TemporaryDirectory(prefix="pages-") as tmp:
            env = dict(os.environ, GIT_INDEX_FILE=str(Path(tmp) / "index"))
            git("read-tree", parent, env=env)
            for item in ("channel.json", "index.html"):
                blob = git("rev-parse", "HEAD:landing/" + item)
                git("update-index", "--add", "--cacheinfo", f"100644,{blob},{item}", env=env)
            tree = git("write-tree", env=env)
            commit = git("commit-tree", tree, "-p", parent, "-m", "Publish " + tag)
            git("push", "origin", f"{head}:refs/heads/release", f"{commit}:refs/heads/{BRANCH}", "--atomic")
    for i in range(30):
        try:
            with http.urlopen(PAGES + "channel.json", timeout=10) as response:
                if response.read().strip() == signed.strip():
                    print("Live channel", tag)
                    return
        except OSError:
            pass
        time.sleep(5)
    raise SystemExit("Check GitHub Pages deployment before retrying")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--notes", required=True)
    args = parser.parse_args()
    publish(args.folder.resolve(strict=True), args.notes)
