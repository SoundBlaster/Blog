"""Read-only check of the imported content against the restored Docker instance."""
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from itertools import chain
import json
import os
from pathlib import Path
from urllib.parse import urlsplit, quote, unquote
from urllib.error import HTTPError
from urllib.request import urlopen
from bs4 import BeautifulSoup

root = Path(os.environ["BLOG_BUILD_ROOT"])
preview = root / "preview/public/new-blog"
release = root / "release/public/new-blog"
sites = {preview: "http://127.0.0.1:8788/new-blog/", release: "http://127.0.0.1:8789/new-blog/"}
wordpress = "http://127.0.0.1:8787"

def api(kind):
    with urlopen(wordpress + "/wp-json/wp/v2/" + kind + "?status=publish&per_page=100&_fields=id,content,title,link",timeout=20) as response:
        rows = json.load(response)
        assert len(rows) == int(response.headers["X-WP-Total"])
        return rows

def check_file(tree, file):
    local = sites[tree]
    rel = file.relative_to(tree).as_posix()
    path = rel.removesuffix("index.html")
    with urlopen(local + quote(path),timeout=15) as response:
        assert response.status == 200 and response.url.startswith(local),path
        assert response.read() == file.read_bytes(),path

def code(soup):
    return ["\n".join(x.get_text().strip().splitlines()) for x in soup.select('pre')]

def check_post(post):
    path = unquote(urlsplit(post["link"]).path).lstrip("/")
    before = BeautifulSoup(post["content"]["rendered"], "html.parser")
    assert (release / path / "index.html").is_file(), path
    after = BeautifulSoup((preview / path / "index.html").read_text(),"html.parser").select_one(".prose")
    assert after and after.h1.get_text() == BeautifulSoup(post["title"]["rendered"], "html.parser").get_text().strip(), path
    assert code(before)==code(after), f"Code sample mismatch: {path}"
    links = {a.get('href') for a in after.select("a")}
    for a in before.select("a[href]"):
        href = a["href"]
        if href.startswith(wordpress) or '/wp-content/uploads/' in href:
            continue
        assert href in links, f"Link mismatch: {path} → {href}"
    return len(code(before))

rows = list(chain(api("posts"),api("pages")))
print("Restored URLs:", len(rows), "Code blocks:", sum(map(check_post,rows)))
for tree in (release,preview):
    files = [p for p in tree.rglob("*") if p.is_file()]
    suffixes = Counter(p.suffix for p in files)
    assert not set(suffixes).intersection({".sql",".php",".gz",".zip",".env",".py",".swift"})
    for file in files:
        if file.suffix == ".md":
            assert file.name == "article.md" and file.with_suffix(".json").is_file(),file
            assert json.loads(file.with_suffix(".json").read_bytes())["markdown"] == file.read_text(),file
        if file.suffix in {".html",".js",".css",".json",".md",".txt",".xml"}:
            text = file.read_text()
            assert "127.0.0.1:8787" not in text, file
            if tree == release:
                assert "solar-democracy" not in text and "к солнечной демократии" not in text, file
    print(tree.parents[1].name, len(files), "files,", suffixes[".html"],"pages")
    with ThreadPoolExecutor(max_workers=5) as pool:
        list(pool.map(lambda file: check_file(tree, file), files))
    print("Nginx served all files byte-for-byte at", sites[tree])
assert not (release / "solar-democracy").exists()
for path in ("solar-democracy/", "solar-democracy/cover.webp", "revision.txt", "live.js"):
    try:
        with urlopen(sites[release] + path, timeout=15):
            raise AssertionError(f"Preview file exposed by release: {path}")
    except HTTPError as error:
        assert error.code == 404, path
print("Release does not serve the preview essay or live reload")
