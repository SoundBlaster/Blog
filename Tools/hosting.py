"""Check the REG.RU document root without printing account or file contents."""
import ftplib
from hashlib import sha256
from io import BytesIO
import os
import ssl
import sys
from urllib.request import urlopen

HOST = "server209.hosting.reg.ru"
LIVE = "/www/egormerkushev.ru"
STAGING = LIVE + "/new-blog"
ISSUER = "https://secure.globalsign.com/cacert/gsgccr6alphasslca2025.crt"
WP_RULES = "00339b5f4478036afee61d18c297875b75ee89382a5ea4f78ec168d0e25d2da3"
WP_FILES = set("""
.htaccess index.php index.html_ license.txt readme.html xmlrpc.php wp-admin wp-includes
wp-content wp-activate.php wp-blog-header.php wp-comments-post.php wp-config-sample.php
wp-config.php wp-cron.php wp-links-opml.php wp-load.php wp-login.php wp-mail.php
wp-settings.php wp-signup.php wp-trackback.php
7of10 8ball buildhunter dreams fkpm2 markermap voxelrace new-blog
""".split())


def connect():
    env = os.environ
    if (env["FTP_HOST"], env["FTP_PORT"], env["FTP_REMOTE_ROOT"]) != (HOST, "21", STAGING):
        raise ValueError("Unexpected hosting target")
    if not env.get("FTP_USER") or not env.get("FTP_PASSWORD"):
        raise ValueError("Missing hosting credentials")
    context = ssl.create_default_context()
    context.verify_flags &= ~ssl.VERIFY_X509_PARTIAL_CHAIN
    with urlopen(ISSUER, timeout=20) as response:
        context.load_verify_locations(cadata=ssl.DER_cert_to_PEM_cert(response.read()))
    ftp = ftplib.FTP_TLS(context=context, timeout=30)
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
    if not entries:
        raise ValueError("Empty listing")
    return entries


def read_bytes(ftp, file):
    data = BytesIO()
    ftp.retrbinary("RETR " + file, data.write)
    return data.getvalue()


def inspect(ftp):
    for parent, key in (("/", "www"), ("/www", "egormerkushev.ru")):
        entries = listing(ftp, parent)
        print(f"Parent {parent}, expected directory type and mode: {entries[key][0]}")
    root = listing(ftp, LIVE)
    print(f"Document root: {len(root)} entries, expected WP: {len(root.keys() & WP_FILES)}")
    print(f"Additional entries: {len(root.keys() - WP_FILES)}, ACME directory: {'.well-known' in root}")
    if ".htaccess" in root:
        rules = read_bytes(ftp, LIVE + "/.htaccess")
        print("WordPress rules match backup:", sha256(rules).hexdigest() == WP_RULES)
    stage = listing(ftp, STAGING)
    print(f"Staging: {len(stage)} entries, own rules: {'.htaccess' in stage}")
    print("Read-only inspection complete.")


if __name__ == "__main__":
    if sys.argv[1:] != ["inspect"]:
        sys.exit("Expected inspect")
    with connect() as client:
        inspect(client)
