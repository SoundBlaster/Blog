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

TARGET = os.environ.get("BLOG_TARGET", "staging")
if TARGET not in {"staging", "production"}:
    raise ValueError("Unsupported publication target")
PRODUCTION = TARGET == "production"
STATE = "repos/SoundBlaster/Blog/contents/" + ("production.json" if PRODUCTION else "manifest.json")
BRANCH = "deploy-state"
SITE = "https://egormerkushev.ru/" + ("" if PRODUCTION else "new-blog/")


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
    payload = dict(message=message, branch=BRANCH,
                   content=base64.b64encode(data.encode()).decode())
    if sha is not None:
        payload["sha"] = sha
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
    if PRODUCTION:
        from production import rules
        Path("site/.htaccess").write_bytes(rules())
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
    directives = {s.strip().lower() for s in headers.get("X-Robots-Tag", "").split(",")}
    if PRODUCTION and {"noindex", "nofollow", "none"} & directives:
        raise RuntimeError(f"Production indexing blocked: {path}")
    types = {".md": {"text/markdown"}, ".txt": {"text/plain"}, ".json": {"application/json"},
             ".xml": {"application/rss+xml", "application/xml", "text/xml"}}
    if path.suffix not in types:
        return
    if headers.get_content_type() not in types[path.suffix]:
        raise RuntimeError(f"Wrong Content-Type: {path}")
    if path.suffix in {".md", ".txt"} and headers.get_content_charset() != "utf-8":
        raise RuntimeError(f"Missing UTF-8 charset: {path}")
    if not PRODUCTION and not {"noindex", "nofollow"} <= directives:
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
    # .htaccess is read back over FTPS in the upload step. It must not be public.
    public = [name for name in changed if name != ".htaccess"]
    with ThreadPoolExecutor(max_workers=4) as pool:
        list(pool.map(lambda name: verify(name, current[name]), public))
    save(trusted, sha, current, "Record verified blog files")
    print(f"Verified {len(public)} changed files over HTTPS.")


def initialize():
    if not PRODUCTION:
        raise ValueError("Only the root migration can initialize production state")
    current = inventory(Path("site"))
    if json.loads(Path("verified-production.json").read_text()) != current:
        raise ValueError("Unverified production release")
    # A concurrent or pre-existing state file makes the create request fail.
    save({}, None, current, "Record the first verified production release")


if __name__ == "__main__":
    {"prepare": prepare, "finish": finish, "initialize": initialize}[sys.argv[1]]()
