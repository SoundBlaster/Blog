"""Check the generated blog as a client would. Python standard library only."""
import argparse
from collections import defaultdict
from datetime import date
from email.utils import parsedate_to_datetime
from html import unescape
from html.parser import HTMLParser
import json
from pathlib import Path
import re
from unicodedata import normalize
from urllib.parse import quote, unquote, urljoin, urlsplit
import xml.etree.ElementTree as ET

BASES = {
    "preview": "http://127.0.0.1:8788/new-blog/",
    "staging": "https://egormerkushev.ru/new-blog/",
    "production": "https://egormerkushev.ru/",
}
AUTHOR = "Егор Меркушев"
EXTENSIONS = set("html css js mjs jpg jpeg png svg webp avif gif ico woff2 mp4 webm pdf json txt xml md".split())


def require(condition, message):
    if not condition:
        raise ValueError(message)


def inventory(root, mode):
    files = {}
    for entry in root.rglob("*"):
        name = normalize("NFC", entry.relative_to(root).as_posix())
        require(not entry.is_symlink() and not entry.name.startswith("."), f"Unsafe file: {name}")
        if mode != "preview":
            require(entry.name not in ("solar-democracy", "live.js", "revision.txt"), f"Preview file: {name}")
        if mode == "production":
            require(name.split("/", 1)[0].casefold() not in
                    {"new-blog", "wp-admin", "wp-content", "wp-includes", "wp-json"},
                    f"Reserved production path: {name}")
        if entry.is_dir():
            continue
        ext = entry.suffix[1:].lower()
        require(entry.is_file() and ext in EXTENSIONS and name not in files, f"Unexpected file: {name}")
        if mode != "preview" and ext in {"html", "xml", "md", "json", "txt", "js", "css"}:
            text = entry.read_text(encoding="utf-8")
            require(not re.search(r"solar-democracy|(?:localhost|127\.0\.0\.1):878[789]\b", text),
                    f"Preview reference in {name}")
        files[name] = entry
    require({"index.html", "archive/index.html", "projects/index.html", "search.json",
             "rss.xml", "articles.json"} <= files.keys(), "Incomplete site")
    require(("llms.txt" in files) == (mode != "preview"), "Unexpected llms.txt policy")
    for name in ("robots.txt", "sitemap.xml"):
        require((name in files) == (mode == "production"), f"Wrong mode for {name}")
    return files


def check_sources(content, files, base, mode, urls):
    expected = set()
    for source in content.glob("*/article.md"):
        header = source.read_text(encoding="utf-8").split("\n---\n", 1)[0]
        fields = {k.strip(): v.strip() for k, v in
                  (line.split(":", 1) for line in header.splitlines()[1:] if line.strip())}
        route = normalize("NFC", fields.get("path", "").strip().lstrip("/"))
        if fields.get("draft", "").strip() == "true" and mode != "preview":
            if route:
                require(not any(name.startswith(route) for name in files), f"Draft assets from {source}")
            continue
        expected.add(base + quote(route))
    if mode == "preview" and "solar-democracy/index.html" in files:
        expected.add(base + "solar-democracy/")
    require(urls == expected, f"Sources and published entries differ: {urls ^ expected}")


class Head(HTMLParser):
    def __init__(self, file):
        super().__init__()
        self.file = file
        self.values = defaultdict(list)
        self.capture = None
        self.feed(file.read_text(encoding="utf-8").split("</head>", 1)[0])
        self.close()

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if tag == "html":
            self.values["lang"].append(a.get("lang"))
        elif tag == "meta":
            self.values[a.get("property") or a.get("name")].append(a.get("content"))
        elif tag == "link" and a.get("rel") in ("alternate", "canonical"):
            self.values[a.get("type") or a["rel"]].append(a.get("href"))
        elif tag == "title" or (tag == "script" and a.get("type") == "application/ld+json"):
            self.capture = tag

    def handle_data(self, data):
        if self.capture:
            self.values[self.capture].append(data)

    def handle_endtag(self, tag):
        if tag == self.capture:
            self.capture = None

    def one(self, name):
        values = self.values[name]
        require(len(values) == 1 and values[0] and values[0].strip(), f"{self.file}: expected one {name}")
        return values[0]


def check_head(file, url, base, mode, assets, entry):
    head = Head(file)
    for key in ("title", "lang", "description", "og:title", "og:description", "og:image:alt", "og:locale"):
        head.one(key)
    for key in ("canonical", "og:url"):
        require(head.one(key) == url, f"Incorrect {key}: {url}")
    require(head.one("og:image") in assets, f"Missing social image: {url}")
    robots = [] if mode == "production" else ["noindex,nofollow"]
    require(head.values["robots"] == robots, f"Wrong indexing policy: {url}")
    schema = json.loads(head.one("script"))
    require(schema["@context"] == "https://schema.org" and schema["url"] == url, f"Bad JSON-LD: {url}")
    post = entry and entry["kind"] == "article"
    require(head.one("og:type") == ("article" if post else "website"), f"Wrong OG type: {url}")
    require((schema["@type"] == "BlogPosting") == bool(post), f"Wrong BlogPosting: {url}")
    if entry or url in {base, base + "archive/", base + "projects/"}:
        require(head.one("application/rss+xml") == base + "rss.xml", f"RSS link: {url}")
        author = schema["author"]
        require(author["@type"] == "Person" and author["name"] == AUTHOR and author["url"] == base
                and "https://github.com/SoundBlaster" in author["sameAs"], f"Missing author: {url}")
    if url == base:
        require(head.one("application/json") == base + "articles.json", "Missing articles.json link")
    if entry:
        require(head.one("text/markdown") == entry["markdownURL"] and
                head.one("application/json") == entry["jsonURL"], f"Missing alternates: {url}")
        require(head.one("lang") == schema["inLanguage"] == entry["language"] and
                head.one("description") == head.one("og:description") == schema["description"] == entry["summary"]
                and schema["datePublished"] == entry["date"], f"Inconsistent metadata: {url}")
        if post:
            require(schema["mainEntityOfPage"] == url and schema["headline"] == entry["title"]
                    and head.one("article:published_time") == entry["date"], f"Invalid BlogPosting: {url}")


def check_body(html, markdown, url):
    # Only compare elements rendered by ArticleBody. Navigation, covers and
    # custom interactive elements surrounding the prose have no Markdown source.
    _, marker, prose = html.partition('<div class="prose">')
    require(marker, f"Missing article body: {url}")
    prose = prose.partition("</article>")[0]
    for code in re.findall(r"<pre[^>]*><code>(.*?)</code></pre>", prose, re.S):
        require(unescape(code).strip("\n") in markdown, f"Markdown lost code: {url}")
    decoded = unquote(markdown)
    for href in re.findall(r'<(?:a href|img loading="lazy" src)="([^"]+)"', prose):
        target = urljoin(url, unescape(href))
        require(unquote(target) in decoded, f"Markdown lost a link: {url} -> {target}")


def check_exports(files, base, assets):
    entries = json.loads(files["articles.json"].read_bytes())
    by_url = {}
    exports = set()
    required = {"url", "title", "date", "topic", "author", "kind", "language", "summary", "markdownURL", "jsonURL"}
    for row in entries:
        url = row["url"]
        require(required <= row.keys() <= required | {"cover"} and all(row.values()), f"Invalid fields: {url}")
        require(url.startswith(base) and url.endswith("/") and url not in by_url, f"Wrong article URL: {url}")
        require(row["author"] == AUTHOR and row["kind"] in ("article", "page"), f"Invalid entry: {url}")
        date.fromisoformat(row["date"])
        if "cover" in row:
            require(row["cover"] in assets, f"Missing cover: {url}")
        md, js = url + "article.md", url + "article.json"
        require(row["markdownURL"] == md and row["jsonURL"] == js, f"Invalid export URLs: {url}")
        markdown = assets[md].read_text(encoding="utf-8")
        require(markdown.startswith("# " + row["title"] + "\n\n") and
                markdown.partition("\n<" + url + ">\n\n")[2].strip(), f"Invalid Markdown: {url}")
        require(json.loads(assets[js].read_bytes()) == dict(row, markdown=markdown), f"Inconsistent JSON: {url}")
        check_body(assets[url + "index.html"].read_text(encoding="utf-8"), markdown, url)
        exports.update((md, js))
        by_url[url] = row
    actual = {url for url in assets if url.lower().endswith((".md", "/article.json"))}
    require(actual == exports, f"Unlisted or missing exports: {actual ^ exports}")
    require(by_url, "No articles in index")
    return by_url


def check_discovery(files, base, mode, assets, pages, entries, feed_ids=None):
    posts = [e for e in entries.values() if e["kind"] == "article"]
    rss = ET.parse(files["rss.xml"]).getroot()
    channel = rss.find("channel")
    require(rss.tag == "rss" and rss.get("version") == "2.0" and channel.findtext("link") == base
            and channel.find("{http://www.w3.org/2005/Atom}link").get("href") == base + "rss.xml",
            "Wrong RSS channel")
    items = channel.findall("item")
    require(len(items) == len(posts) and posts == sorted(posts, key=lambda e: e["date"], reverse=True),
            "Wrong RSS count or order")
    seen_guids = set()
    for item, row in zip(items, posts):
        url = row["url"]
        guid = item.findtext("guid")
        require(guid and guid not in seen_guids, f"Missing or repeated RSS GUID: {url}")
        seen_guids.add(guid)
        if mode != "production" or feed_ids is not None:
            require(guid == (feed_ids or {}).get(url, url), f"Changed RSS GUID: {url}")
        require(item.find("guid").get("isPermaLink") == ("true" if guid == url else "false") and
                item.findtext("link") == url and
                item.findtext("title") == row["title"] and item.findtext("description") == row["summary"]
                and parsedate_to_datetime(item.findtext("pubDate")).date().isoformat() == row["date"],
                f"Inconsistent RSS entry: {url}")
    if mode != "preview":
        text = files["llms.txt"].read_text(encoding="utf-8")
        links = re.findall(r"^- \[.+?\]\(([^)]+)\): ", text, re.M)
        require(text.startswith("# " + AUTHOR + "\n") and base + "articles.json" in links, "Bad llms.txt")
        require(sorted(link for link in links if link.endswith(".md")) == sorted(e["markdownURL"] for e in entries.values()),
                "llms.txt and articles.json disagree")
        for url in links:
            parsed = urlsplit(url)
            external = parsed.scheme == "https" and parsed.hostname and parsed.hostname != urlsplit(base).hostname
            require(external or url in pages or url in assets,
                    f"Invalid llms.txt link: {url}")
    if mode == "production":
        require(files["robots.txt"].read_text().splitlines() ==
                ["User-agent: *", "Allow: /", "", "Sitemap: " + base + "sitemap.xml"], "Wrong robots.txt")
        ns = "{http://www.sitemaps.org/schemas/sitemap/0.9}"
        sitemap = ET.parse(files["sitemap.xml"]).getroot()
        locations = [node.text for node in sitemap.findall(ns + "url/" + ns + "loc")]
        require(sitemap.tag == ns + "urlset" and sorted(locations) == sorted(pages), "Wrong sitemap URLs")
    return len(posts)


def audit(root, mode, content=None):
    base = BASES[mode]
    files = inventory(root, mode)
    assets = {base + quote(name): file for name, file in files.items()}
    pages = {url.removesuffix("index.html") if url.endswith("/index.html") else url: file
             for url, file in assets.items() if url.endswith(".html")}
    entries = check_exports(files, base, assets)
    require(entries.keys() <= pages.keys(), "Index references missing HTML")
    if content is not None:
        check_sources(content, files, base, mode, set(entries))
    for url, file in pages.items():
        check_head(file, url, base, mode, assets, entries.get(url))
    feed_ids = None
    if mode == "production" and content is not None:
        if __package__:
            from . import production
        else:
            import production
        catalog = production.catalog(content)
        routes = production.routes(content)
        feed_ids = {base + quote(path.lstrip("/")): catalog["guids"][f"wp-{key}"]
                    for key, path in routes.items() if f"wp-{key}" in catalog["guids"]}
        for group in catalog["collections"]:
            path = group["path"].lstrip("/") + "index.html"
            targets = {routes[key] for key in group["posts"] if key in routes}
            if len(group["posts"]) > 1 and targets:
                html = files[path].read_text(encoding="utf-8")
                require(set(re.findall(r'<a class="row" href="([^"]+)">', html)) == targets,
                        f"Wrong archive entries: {path}")
        for path, target in production.aliases(content):
            require(target.lstrip("/") + "index.html" in files and path.lstrip("/") + "index.html" not in files,
                    f"Invalid WordPress alias: {path}")
    count = check_discovery(files, base, mode, assets, pages, entries, feed_ids)
    print(f"Verified {mode}: {len(files)} files, {len(pages)} HTML pages, {count} RSS items, "
          f"{len(entries)} Markdown/JSON pairs.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=BASES)
    parser.add_argument("root", type=Path)
    parser.add_argument("--content", type=Path)
    args = parser.parse_args()
    audit(args.root, args.mode, args.content)
