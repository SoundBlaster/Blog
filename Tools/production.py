"""Build the root-only Apache rules from public, validated WordPress routes."""
import json
from pathlib import Path
import re
from unicodedata import normalize
from urllib.parse import quote

ORIGIN = "https://egormerkushev.ru"
MARKER = b"# egormerkushev.ru static v1\n"
CONTENT = Path("Content/Articles")
MEDIA = Path("Tools/wordpress-media.json")


def media_inventory():
    files = json.loads(MEDIA.read_bytes())
    for name, digest in files.items():
        if not (re.fullmatch(r"wp-content/uploads/20[0-9]{2}/[01][0-9]/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.(?:jpe?g|png)", name)
                and re.fullmatch("[a-f0-9]{64}", digest)):
            raise ValueError("Unexpected legacy image")
    return files


def routes(content=CONTENT):
    """Map public source IDs to decoded paths. Drafts never get aliases."""
    result = {}
    for source in sorted(content.glob("wp-*/article.md")):
        key = source.parent.name
        if not re.fullmatch("wp-[1-9][0-9]*", key):
            continue
        header = source.read_text(encoding="utf-8").split("\n---\n", 1)[0]
        fields = dict(line.split(":", 1) for line in header.splitlines()[1:] if line.strip())
        if fields.get("draft", "").strip() == "true":
            continue
        path = normalize("NFC", fields["path"].strip())
        if not re.fullmatch(r"/(?:[\w-]+/)+", path):
            raise ValueError(f"Invalid WordPress target: {key}")
        result[int(key[3:])] = path
    return result


def catalog(content=CONTENT):
    return json.loads((content.parent / "WordPress.json").read_bytes())


def aliases(content=CONTENT):
    pages = routes(content)
    for group in catalog(content)["collections"]:
        path = group["path"]
        if not re.fullmatch(r"/(?:tag|category|type)/[\w-]+/", path):
            raise ValueError("Invalid legacy collection path")
        if len(group["posts"]) == 1 and group["posts"][0] in pages:
            yield path, pages[group["posts"][0]]


def rules(content=CONTENT):
    # Absolute, pre-encoded destinations avoid proxy ports and double escaping.
    lines = [MARKER.decode().strip(), "DirectoryIndex index.html", "Options -Indexes",
             "AddCharset UTF-8 .md .txt", "RewriteEngine On",
             r"RewriteCond %{HTTP_HOST} ^www\.egormerkushev\.ru(:[0-9]+)?$ [NC]",
             "RewriteRule ^ " + ORIGIN + "%{REQUEST_URI} [R=301,L,NE]",
             r"RewriteRule ^new-blog(?:/|$) - [L]"]

    def redirect(pattern, path):
        # Otherwise %80, for instance, expands the eighth RewriteCond capture.
        path = path.replace("%", r"\%")
        lines.append(f"RewriteRule ^{pattern}$ {ORIGIN}{path} [R=301,L,NE,QSD]")

    index = r"(?:index\.php)?"
    lines.append(r"RewriteCond %{QUERY_STRING} (^|&)feed=(rss2?|rdf|atom)(&|$) [NC]")
    redirect(index, "/rss.xml")
    redirect(r"(?:(?:feed/)?(?:feed|rss2?|atom|rdf)/?|wp-(?:rss2?|atom|rdf)\.php)", "/rss.xml")
    redirect(r"(?:wp-sitemap(?:-[a-z0-9_-]+)?|sitemap_index)\.xml", "/sitemap.xml")
    redirect(r"(?:author/egor/|(?:author/egor/)?page/[1-9][0-9]*/?)", "/archive/")
    redirect(r"(20[0-9]{2})(?:/[01][0-9](?:/[0-3][0-9])?)?/?", "/archive/#y$1")
    for post, path in routes(content).items():
        lines.append(f"RewriteCond %{{QUERY_STRING}} (^|&)(p|page_id)={post}(&|$)")
        redirect(index, quote(path))
    redirect(r"index\.php", "/")
    for path, target in aliases(content):
        redirect(path.strip("/") + "/?", quote(target))
    for group in catalog(content)["collections"]:
        if len(group["posts"]) > 1:
            redirect(group["path"].strip("/") + "/page/[1-9][0-9]*/?", quote(group["path"]))
    return ("\n".join(lines) + "\n").encode()


if __name__ == "__main__":
    import sys
    sys.stdout.buffer.write(rules())
