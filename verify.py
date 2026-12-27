"""Run from the Compose project directory. Never follow off-site redirects."""
from concurrent.futures import ThreadPoolExecutor
from html.parser import HTMLParser
from http.cookiejar import CookieJar
from pathlib import Path
from urllib.parse import urljoin, urlsplit, urlencode, quote
from urllib.request import build_opener, HTTPRedirectHandler, HTTPCookieProcessor
import json

base = "http://127.0.0.1:8787"
def local(url):
    if not url.startswith(base + "/"):
        raise ValueError("Unexpected external URL")
    return url

class Redirect(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return super().redirect_request(req, fp, code, msg, headers, local(newurl))

def get(url):
    with build_opener(Redirect()).open(local(quote(url,safe=":/%?&=+@,;~")), timeout=40) as r:
        return r.read(), r.headers.get_content_type()

class Assets(HTMLParser):
    def __init__(self):
        super().__init__()
        self.urls = set()
    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        url = a.get("src") if tag in ("img","script") else a.get("href") if tag == "link" and a.get("rel") == "stylesheet" else None
        if url:
            self.urls.add(urljoin(base + "/", url))

def page(url):
    data, mime = get(url)
    assert mime == "text/html" and b"</html>" in data and b"wp-content" in data, url
    assets = Assets()
    assets.feed(data.decode())
    return assets.urls

def asset(url):
    try:
        data, mime = get(url)
        assert data and mime != "text/html", url
    except Exception as e:
        print("Asset error",url, str(e)[:80])
        return url

if __name__ == "__main__":
    urls = {base + "/"}
    for kind in ("posts","pages"):
        rows = json.loads(get(base + "/wp-json/wp/v2/" + kind + "?per_page=100&_fields=link")[0])
        print(kind, len(rows), flush=True)
        assert rows
        urls.update(row["link"] for row in rows)
    with ThreadPoolExecutor(4) as pool:
        assets = set().union(*pool.map(page, sorted(urls)))
        external = {u for u in assets if urlsplit(u).netloc != urlsplit(base).netloc}
        print("HTML", len(urls), "local assets",len(assets-external),"external skipped",len(external),flush=True)
        print("External hosts",set(urlsplit(u).hostname for u in external))
        failed = list(filter(None,pool.map(asset, sorted(assets-external))))
        print("Missing assets",len(failed))
    data = next(line[9:] for line in Path(".env").read_text().splitlines() if line.startswith("DATA_DIR="))
    password = (Path(data)/"admin-password.txt").read_text().strip()
    jar = CookieJar()
    browser = build_opener(Redirect(), HTTPCookieProcessor(jar))
    login = base + "/wp-login.php"
    browser.open(login,timeout=30).read()
    payload = urlencode(dict(log="blog_local",pwd=password,testcookie="1",redirect_to=base+"/wp-admin/")).encode()
    with browser.open(login, payload, timeout=40) as r:
        assert r.url.startswith(base+"/wp-admin/") and b"wpadminbar" in r.read()
    print("Admin login OK")
    for folder in (Path(data)/"site").glob("*/index.html"):
        assert get(base + "/" + folder.parent.name + "/")[0] == folder.read_bytes()
        print("Static OK",folder.parent.name)
    if failed:
        raise SystemExit("Some local assets are missing")
