"""Inspect REG.RU, guard production writes and restore the preserved WordPress tree."""
import ftplib
from functools import lru_cache
from hashlib import sha256
from io import BytesIO
import os
from pathlib import Path
import ssl
import sys
from urllib.request import urlopen

HOST = "server209.hosting.reg.ru"
LIVE = "/www/egormerkushev.ru"
STAGING = LIVE + "/new-blog"
BACKUP = "/egormerkushev-before-static"
PARKED = "/egormerkushev-after-rollback"
ISSUER = "https://secure.globalsign.com/cacert/gsgccr6alphasslca2025.crt"
WP_RULES = "00339b5f4478036afee61d18c297875b75ee89382a5ea4f78ec168d0e25d2da3"
WP_FILES = set("""
.htaccess index.php index.html_ license.txt readme.html xmlrpc.php wp-admin wp-includes
wp-content wp-activate.php wp-blog-header.php wp-comments-post.php wp-config-sample.php
wp-config.php wp-cron.php wp-links-opml.php wp-load.php wp-login.php wp-mail.php
wp-settings.php wp-signup.php wp-trackback.php
7of10 8ball buildhunter dreams fkpm2 markermap voxelrace new-blog
""".split())


@lru_cache(maxsize=1)
def tls():
    context = ssl.create_default_context()
    context.verify_flags &= ~ssl.VERIFY_X509_PARTIAL_CHAIN
    with urlopen(ISSUER, timeout=20) as response:
        context.load_verify_locations(cadata=ssl.DER_cert_to_PEM_cert(response.read()))
    return context


def connect():
    env = os.environ
    if (env["FTP_HOST"], env["FTP_PORT"], env["FTP_REMOTE_ROOT"]) != (HOST, "21", STAGING):
        raise ValueError("Unexpected hosting target")
    if not env.get("FTP_USER") or not env.get("FTP_PASSWORD"):
        raise ValueError("Missing hosting credentials")
    ftp = ftplib.FTP_TLS(context=tls(), timeout=30)
    ftp.connect(HOST, 21)
    ftp.auth()
    ftp.login(env["FTP_USER"], env["FTP_PASSWORD"])
    ftp.prot_p()
    return ftp


def listing(ftp, directory):
    ftp.cwd(directory)
    if ftp.pwd() != directory:
        raise ValueError("Unexpected working directory")
    lines = []
    ftp.retrlines("LIST -a", lines.append)
    entries = {}
    for line in lines:
        if line.startswith("total "):
            continue
        mode, _, _, _, size, _, _, _, name = line.split(maxsplit=8)
        if name not in {".", ".."}:
            entries[name] = (mode, int(size))
    # The only hosted domain can briefly be absent between two renames.
    if not entries and directory != "/www":
        raise ValueError("Empty listing")
    return entries


def read_bytes(ftp, file):
    data = BytesIO()
    ftp.retrbinary("RETR " + file, data.write)
    return data.getvalue()


def require_wordpress(ftp, path=LIVE):
    root = listing(ftp, path)
    if root.keys() != WP_FILES or any(mode[0] not in "d-" for mode, _ in root.values()):
        raise ValueError("Unexpected WordPress inventory. Review the hosting backup first.")
    if sha256(read_bytes(ftp, path + "/.htaccess")).hexdigest() != WP_RULES:
        raise ValueError("The WordPress rewrite rules have changed.")


def require_static(ftp, marker, path=LIVE):
    root = listing(ftp, path)
    required = {"index.html", "sitemap.xml", "robots.txt", "new-blog", ".htaccess"}
    if (not required <= root.keys() or {"wp-admin", "wp-includes", "wp-json"} & root.keys()
            or any(name.lower().endswith(".php") for name in root)):
        raise ValueError("The static site is not active")
    if not read_bytes(ftp, path + "/.htaccess").startswith(marker):
        raise ValueError("Unknown production configuration")


def require_absent(ftp, path):
    parent, name = path.rsplit("/", 1)
    if name in listing(ftp, parent or "/"):
        raise ValueError(f"Refusing to replace {path}")


def swap(ftp, source, destination):
    """Never remove the live tree. Restore it immediately if promotion fails."""
    require_absent(ftp, destination)
    ftp.cwd("/")
    try:
        ftp.rename(LIVE, destination)
    except (OSError, EOFError):
        # The server may have applied a rename before its reply was lost.
        with connect() as recovery:
            if LIVE.split("/")[-1] not in listing(recovery, "/www"):
                recovery.rename(destination, LIVE)
        raise
    try:
        ftp.rename(source, LIVE)
    except BaseException:
        try:
            ftp.rename(destination, LIVE)
        except (OSError, EOFError, ftplib.Error):
            with connect() as recovery:
                if LIVE.split("/")[-1] not in listing(recovery, "/www"):
                    recovery.rename(destination, LIVE)
                elif source.split("/")[-1] not in listing(recovery, "/"):
                    # The second rename succeeded. Confirm via a new connection.
                    return
        raise


def rollback(marker):
    with connect() as ftp:
        require_wordpress(ftp, BACKUP)
        if LIVE.split("/")[-1] in listing(ftp, "/www"):
            require_static(ftp, marker)
            swap(ftp, BACKUP, PARKED)
        else:
            # Interrupted after the first rename.
            ftp.cwd("/")
            ftp.rename(BACKUP, LIVE)
    with connect() as restored:
        require_wordpress(restored)
    print("Restored the preserved WordPress directory.")


def inspect(ftp):
    for parent, key in (("/", "www"), ("/www", "egormerkushev.ru")):
        entries = listing(ftp, parent)
        print(f"Parent {parent}, expected directory type and mode: {entries[key][0]}")
    root = listing(ftp, LIVE)
    if "index.php" in root:
        require_wordpress(ftp)
        print("WordPress inventory and rewrite rules match the backup.")
    else:
        from production import MARKER
        require_static(ftp, MARKER)
        require_wordpress(ftp, BACKUP)
        print("Static production and WordPress recovery directories confirmed.")
    stage = listing(ftp, STAGING)
    print(f"Staging: {len(stage)} entries, own rules: {'.htaccess' in stage}")
    print("Read-only inspection complete.")


if __name__ == "__main__":
    if sys.argv[1:] == ["restore-wordpress"]:
        from production import MARKER
        rollback(MARKER)
        sys.exit(0)
    if sys.argv[1:] not in (["inspect"], ["check-static"], ["check-rules"]):
        sys.exit("Unknown hosting operation")
    with connect() as client:
        if sys.argv[1] == "inspect":
            inspect(client)
        else:
            from production import MARKER
            require_static(client, MARKER)
            if sys.argv[1] == "check-rules" and (
                read_bytes(client, LIVE + "/.htaccess") != Path("delta/.htaccess").read_bytes()
            ):
                raise RuntimeError("Production rules not installed")
