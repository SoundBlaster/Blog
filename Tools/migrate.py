"""One-time move from WordPress. No file deletion, DNS changes or database access."""
from concurrent.futures import ThreadPoolExecutor
import ftplib
from io import BytesIO
import json
import os
from pathlib import Path
import re
import sys
from urllib.error import HTTPError
from urllib.parse import quote
from urllib.request import urlopen

from Tools import deploy, hosting, production

LIVE = hosting.LIVE
BACKUP = "/egormerkushev-before-static"
PARKED = "/egormerkushev-after-rollback"
MEDIA = Path("Tools/wordpress-media.json")
WORKERS = 3
# REG.RU emits this exact, empty 133-byte meta refresh before routing wp-login.php.
# This is a public response fingerprint. Never accept an arbitrary 200 or a form.
LOGIN_INTERSTITIAL = "ee136cbbd24dc0450f4166cc83d62ef5658652cbb32f94cf9d18f45216e26d80"


def candidate():
    run = os.environ["GITHUB_RUN_ID"]
    attempt = os.environ["GITHUB_RUN_ATTEMPT"]
    if not run.isdecimal() or not attempt.isdecimal():
        raise ValueError("Invalid release identifier")
    return f"/egormerkushev-static-{run}-{attempt}"


def media_inventory():
    files = json.loads(MEDIA.read_bytes())
    for name, digest in files.items():
        if not (re.fullmatch(r"wp-content/uploads/20[0-9]{2}/[01][0-9]/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.(?:jpe?g|png)", name)
                and re.fullmatch("[a-f0-9]{64}", digest)):
            raise ValueError("Unexpected legacy image")
    return files


def release():
    files = deploy.inventory(Path("site"))
    stage = {"new-blog/" + name: value for name, value in deploy.inventory(Path("stage")).items()}
    images = media_inventory()
    if any(name.startswith(("wp-content/", "new-blog/")) for name in files):
        raise ValueError("Reserved production directory")
    return {**files, **stage, **images}


def require_absent(ftp, path):
    parent, name = path.rsplit("/", 1)
    if name in hosting.listing(ftp, parent or "/"):
        raise ValueError(f"Refusing to replace {path}")


def transfer_batch(directory, batch):
    # Read back every new file. A broken TLS connection may only retry this
    # runner's private candidate, never a file in the current document root.
    ftp = None
    try:
        for i, (name, expected) in enumerate(batch):
            for attempt in range(3):
                try:
                    if ftp is None:
                        ftp = hosting.connect()
                    if name.startswith("wp-content/"):
                        data = hosting.read_bytes(ftp, LIVE + "/" + name)
                    elif name.startswith("new-blog/"):
                        data = (Path("stage") / name.removeprefix("new-blog/")).read_bytes()
                    else:
                        data = (Path("site") / name).read_bytes()
                    if deploy.digest(data) != expected:
                        raise ValueError(f"Source changed: {name}")
                    remote = directory + "/" + name
                    ftp.storbinary("STOR " + remote, BytesIO(data), blocksize=65536)
                    if deploy.digest(hosting.read_bytes(ftp, remote)) != expected:
                        raise ValueError(f"FTPS mismatch: {name}")
                    break
                except (OSError, EOFError, ftplib.error_temp):
                    if ftp:
                        ftp.close()
                    ftp = None
                    if attempt == 2:
                        raise
            if (i + 1) % 50 == 0:
                print(f"Verified {i + 1}/{len(batch)} files in a transfer batch.")
    finally:
        if ftp:
            ftp.close()


def check_parked_batch(batch):
    with hosting.connect() as ftp:
        for directory, expected in batch:
            parent = PARKED + ("/" + directory if directory else "")
            actual = hosting.listing(ftp, parent)
            if {k: v[0][0] for k, v in actual.items()} != {k: v[0] for k, v in expected.items()}:
                raise ValueError(f"Unexpected entries in the preserved site: {directory}")
            for name, (kind, digest) in expected.items():
                if kind == "-" and deploy.digest(hosting.read_bytes(ftp, parent + "/" + name)) != digest:
                    raise ValueError(f"Preserved file changed: {name}")


def check_parked(files):
    entries = {}
    for name, digest in files.items():
        parts = name.split("/")
        for i, part in enumerate(parts):
            parent = "/".join(parts[:i])
            entries.setdefault(parent, {})[part] = ("-", digest) if i == len(parts) - 1 else ("d", None)
    groups = sorted(entries.items(), key=lambda d: -len(d[1]))
    with ThreadPoolExecutor(max_workers=WORKERS) as pool:
        jobs = [pool.submit(check_parked_batch, groups[n::WORKERS]) for n in range(WORKERS)]
        for job in jobs:
            job.result()


def prepare(reuse=False):
    directory = candidate()
    Path("site/.htaccess").write_bytes(production.rules())
    Path("stage/.htaccess").write_bytes(Path("Tools/staging.htaccess").read_bytes())
    files = release()
    dirs = sorted({p.as_posix() for name in files for p in Path(name).parents if p != Path(".")})
    with hosting.connect() as ftp:
        hosting.require_wordpress(ftp)
        require_absent(ftp, BACKUP)
        require_absent(ftp, directory)
        if reuse:
            hosting.require_static(ftp, production.MARKER, PARKED)
    if reuse:
        print("Checking every path, file type and digest in the parked release without uploading.")
        check_parked(files)
        Path("prepared.json").write_text(json.dumps(files))
        print(f"Reverified {len(files)} files over FTPS. No upload needed.")
        return
    with hosting.connect() as ftp:
        # Exercise both directory moves on an empty, unserved directory.
        probe = "/www/." + directory[1:]
        require_absent(ftp, probe)
        ftp.mkd(directory)
        ftp.cwd("/")
        ftp.rename(directory, probe)
        ftp.rename(probe, directory)
        print("Directory move check passed. WordPress is unchanged.")
        for name in dirs:
            ftp.mkd(directory + "/" + name)
    print(f"Created {len(dirs)} directories. Transferring {len(files)} files outside /www.")
    entries = sorted(files.items())
    with ThreadPoolExecutor(max_workers=WORKERS) as pool:
        jobs = [pool.submit(transfer_batch, directory, entries[n::WORKERS]) for n in range(WORKERS)]
        for job in jobs:
            job.result()
    Path("prepared.json").write_text(json.dumps(files))
    print(f"Verified all {len(files)} files over FTPS, including {len(media_inventory())} old images.")


def swap(ftp, source, destination):
    """Never remove the live tree. Restore it immediately if promotion fails."""
    require_absent(ftp, destination)
    ftp.cwd("/")
    try:
        ftp.rename(LIVE, destination)
    except (OSError, EOFError):
        # The server may have applied a rename before its reply was lost.
        with hosting.connect() as recovery:
            if LIVE.split("/")[-1] not in hosting.listing(recovery, "/www"):
                recovery.rename(destination, LIVE)
        raise
    try:
        ftp.rename(source, LIVE)
    except BaseException:
        try:
            ftp.rename(destination, LIVE)
        except (OSError, EOFError, ftplib.Error):
            with hosting.connect() as recovery:
                if LIVE.split("/")[-1] not in hosting.listing(recovery, "/www"):
                    recovery.rename(destination, LIVE)
                elif source.split("/")[-1] not in hosting.listing(recovery, "/"):
                    # The second rename succeeded. Continue with HTTP verification.
                    return
        raise


def rollback():
    with hosting.connect() as ftp:
        hosting.require_wordpress(ftp, BACKUP)
        if LIVE.split("/")[-1] in hosting.listing(ftp, "/www"):
            hosting.require_static(ftp, production.MARKER)
            swap(ftp, BACKUP, PARKED)
        else:
            # Interrupted after the first rename.
            ftp.cwd("/")
            ftp.rename(BACKUP, LIVE)
        hosting.require_wordpress(ftp)
    print("Restored the preserved WordPress directory.")


def verify_file(name, expected):
    for attempt in range(2):
        try:
            deploy.verify(name, expected)
            return
        except (OSError, RuntimeError):
            if attempt:
                raise


def smoke(files):
    for name in ["index.html", "projects/index.html", "assets/blog.css", "robots.txt",
                 "sitemap.xml", "rss.xml", "articles.json", "llms.txt"]:
        verify_file(name, files[name])
    for old, dest in [("feed/", "rss.xml"), ("wp-sitemap.xml", "sitemap.xml"),
                      ("?p=1", quote(production.routes()[1].lstrip("/")))]:
        with urlopen(deploy.SITE + old, timeout=15) as response:
            if response.url != deploy.SITE + dest:
                raise RuntimeError(f"Wrong redirect: {old}")
    for path in ["wp-login.php", "wp-admin/", "wp-json/", ".htaccess", "solar-democracy/"]:
        try:
            with urlopen(deploy.SITE + path, timeout=15) as response:
                data = response.read(512)
                if (path == "wp-login.php" and response.url == deploy.SITE + path
                        and len(data) == 133 and deploy.digest(data) == LOGIN_INTERSTITIAL):
                    print("Recognized the host's empty login interstitial.")
                    continue
                raise RuntimeError(f"Unexpected public route: {path}, status {response.status}, "
                                   f"prefix SHA-256 {deploy.digest(data)}")
        except HTTPError as error:
            if error.code not in {403, 404, 410}:
                raise


def promote(reuse=False):
    if not deploy.PRODUCTION or release() != json.loads(Path("prepared.json").read_text()):
        raise ValueError("Missing or stale FTPS verification")
    directory = PARKED if reuse else candidate()
    current = deploy.inventory(Path("site"))
    with hosting.connect() as ftp:
        hosting.require_wordpress(ftp)
        hosting.require_static(ftp, production.MARKER, directory)
        if hosting.read_bytes(ftp, directory + "/.htaccess") != production.rules():
            raise RuntimeError("Unverified hosting rules")
        swap(ftp, directory, BACKUP)
    print("Switched document root. Checking live URLs.")
    try:
        smoke(current)
        print("Home, discovery, legacy redirects and protected paths passed.")
        public = {**current, **media_inventory()}
        del public[".htaccess"]
        with ThreadPoolExecutor(max_workers=4) as pool:
            list(pool.map(lambda name: verify_file(name, public[name]), public))
        with urlopen(deploy.SITE + "new-blog/", timeout=20) as response:
            if deploy.digest(response.read()) != deploy.digest(Path("stage/index.html").read_bytes()):
                raise RuntimeError("Staging homepage mismatch")
    except BaseException:
        print("HTTPS verification failed. Restoring WordPress.")
        rollback()
        raise
    Path("verified-production.json").write_text(json.dumps(current))
    print(f"Verified {len(public)} production and legacy files over HTTPS, plus staging.")


if __name__ == "__main__":
    {"prepare": prepare, "promote": promote, "rollback": rollback,
     "recheck": lambda: prepare(True), "resume": lambda: promote(True)}[sys.argv[1]]()
