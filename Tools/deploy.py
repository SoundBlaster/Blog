"""Plan and confirm an incremental publication of the public Blog artifact."""
import base64
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
from urllib.parse import quote
from urllib.request import urlopen

STATE = "repos/SoundBlaster/Blog/contents/manifest.json"
BRANCH = "deploy-state"
SITE = "https://egormerkushev.ru/new-blog/"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def inventory(root):
    result = {}
    for file in sorted(root.rglob("*")):
        if file.is_symlink():
            raise ValueError(f"Unexpected symlink: {file}")
        if file.is_file():
            result[file.relative_to(root).as_posix()] = digest(file.read_bytes())
    if "index.html" not in result:
        raise ValueError("Missing index.html")
    return result


def save(previous, sha, files, message):
    if previous == files:
        return sha
    data = json.dumps(files, sort_keys=True, indent=2, ensure_ascii=False) + "\n"
    payload = dict(message=message, branch=BRANCH, sha=sha,
                   content=base64.b64encode(data.encode()).decode())
    response = subprocess.check_output(
        ["gh", "api", "--method", "PUT", STATE, "--input", "-"],
        input=json.dumps(payload).encode())
    return json.loads(response)["content"]["sha"]


def plan(root, dest, previous):
    current = inventory(root)
    trusted = {p: h for p, h in current.items() if previous.get(p) == h}
    changed = sorted(current.keys() - trusted.keys())
    dest.mkdir()
    for name in changed:
        target = dest / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(root / name, target)
    return current, trusted, changed


def prepare():
    entry = json.loads(subprocess.check_output(["gh", "api", STATE + "?ref=" + BRANCH]))
    previous = json.loads(base64.b64decode(entry["content"]))
    current, trusted, changed = plan(Path("site"), Path("delta"), previous)
    print(f"SHA-256: {len(changed)} changed, {len(trusted)} unchanged, "
          f"{len(previous.keys() - current.keys())} removed from build")
    # Before the first possible upload, forget affected paths. A partial upload
    # must be retried even if the next commit reverts to the previous content.
    sha = save(previous, entry["sha"], trusted, "Invalidate changed paths before upload")
    Path("plan.json").write_text(json.dumps([current, trusted, changed, sha]))
    with open(os.environ["GITHUB_OUTPUT"], "a") as output:
        print(f"count={len(changed)}", file=output)


def verify_headers(path, headers):
    # Staging exports have no HTML head. Check the policy on the same GET.
    types = {".md": {"text/markdown"}, ".txt": {"text/plain"}, ".json": {"application/json"},
             ".xml": {"application/rss+xml", "application/xml", "text/xml"}}
    if path.suffix not in types:
        return
    if headers.get_content_type() not in types[path.suffix]:
        raise RuntimeError(f"Wrong Content-Type: {path}")
    if path.suffix in {".md", ".txt"} and headers.get_content_charset() != "utf-8":
        raise RuntimeError(f"Missing UTF-8 charset: {path}")
    directives = {s.strip().lower() for s in headers.get("X-Robots-Tag", "").split(",")}
    if not {"noindex", "nofollow"} <= directives:
        raise RuntimeError(f"Missing staging X-Robots-Tag: {path}")


def verify(name, expected):
    path = Path(name)
    route = name if path.name != "index.html" else name[:-len("index.html")]
    url = SITE + quote(route)
    with urlopen(url, timeout=45) as response:
        if response.url != url or digest(response.read()) != expected:
            raise RuntimeError(f"Published SHA-256 mismatch: {name}")
        verify_headers(path, response.headers)


def finish():
    current, trusted, changed, sha = json.loads(Path("plan.json").read_text())
    with ThreadPoolExecutor(max_workers=4) as pool:
        list(pool.map(lambda name: verify(name, current[name]), changed))
    save(trusted, sha, current, "Record verified blog files")
    print(f"Verified {len(changed)} changed files over HTTPS.")


if __name__ == "__main__":
    {"prepare": prepare, "finish": finish}[sys.argv[1]]()
