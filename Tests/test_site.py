import json
from pathlib import Path
import tempfile
import unittest

from Tools import check_site as checks


class ReleaseChecks(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.base = checks.BASES["staging"]
        for name in ("index.html", "archive/index.html", "projects/index.html", "search.json",
                     "articles.json", "rss.xml", "llms.txt"):
            self.write(name, "")

    def write(self, name, value):
        file = self.root / name
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(value, encoding="utf-8")
        return file

    def test_root_files_cannot_be_deployed(self):
        checks.inventory(self.root, "staging")
        for name in ("robots.txt", "sitemap.xml", "live.js", "revision.txt", ".env", "dump.sql", "a.php"):
            with self.subTest(name=name):
                file = self.write(name, "")
                with self.assertRaises(ValueError):
                    checks.inventory(self.root, "staging")
                file.unlink()

    def test_symlinks_are_rejected(self):
        (self.root / "link.txt").symlink_to(self.root / "index.html")
        with self.assertRaisesRegex(ValueError, "Unsafe file"):
            checks.inventory(self.root, "staging")

    def test_production_cannot_overwrite_staging_or_wordpress_media(self):
        self.write("robots.txt", "")
        self.write("sitemap.xml", "")
        checks.inventory(self.root, "production")
        for directory in ("new-blog", "wp-content", "wp-admin", "wp-includes", "wp-json"):
            with self.subTest(directory=directory):
                folder = self.root / directory
                folder.mkdir()
                with self.assertRaisesRegex(ValueError, "Reserved production path"):
                    checks.inventory(self.root, "production")
                folder.rmdir()

    def test_preview_links_in_public_indices(self):
        for name in ("rss.xml", "articles.json", "search.json", "llms.txt"):
            with self.subTest(name=name):
                self.write(name, "http://127.0.0.1:8788/new-blog/")
                with self.assertRaisesRegex(ValueError, "Preview reference"):
                    checks.inventory(self.root, "staging")
                self.write(name, "")

    def test_draft_assets_are_rejected_even_when_missing_from_the_index(self):
        self.write("Content/draft/article.md", "---\npath: /private/\ndraft: true\n---\nText")
        with self.assertRaisesRegex(ValueError, "Draft assets"):
            checks.check_sources(self.root / "Content", {"private/cover.jpg"}, self.base, "staging", set())

    def test_staging_requires_noindex_on_standalone_pages(self):
        tags = '<html lang="en"><head><title>Demo</title>'
        for key in ("description", "og:title", "og:description", "og:image:alt", "og:locale", "og:image", "og:url"):
            tags += f'<meta property="{key}" content="{self.base}">'
        tags += f'<link rel="canonical" href="{self.base}"></head>'
        file = self.write("index.html", tags)
        with self.assertRaisesRegex(ValueError, "indexing policy"):
            checks.check_head(file, self.base, self.base, "staging", {self.base}, None)

    def test_only_matched_public_markdown_is_exported(self):
        url = self.base + "hello/"
        row = dict(title="Post", author=checks.AUTHOR, topic="Swift", kind="article", language="en",
                   url=url, date="2025-02-02", summary="Text", markdownURL=url + "article.md",
                   jsonURL=url + "article.json")
        markdown = f"# Post\n\n<{url}>\n\nText"
        index = self.write("articles.json", json.dumps([row]))
        md = self.write("hello/article.md", markdown)
        js = self.write("hello/article.json", json.dumps(dict(row, markdown=markdown)))
        html = self.write("hello/index.html", '<article><div class="prose">Text</div></article>')
        assets = {row["markdownURL"]: md, row["jsonURL"]: js, url + "index.html": html}
        files = {"articles.json": index}
        checks.check_exports(files, self.base, assets)
        with self.assertRaisesRegex(ValueError, "Unlisted"):
            checks.check_exports(files, self.base, {**assets, self.base + "private.md": md})
        md.write_text("---\ndraft: true\n---\n" + markdown)
        with self.assertRaisesRegex(ValueError, "Invalid Markdown"):
            checks.check_exports(files, self.base, assets)
        md.write_text(markdown + " changed")
        with self.assertRaisesRegex(ValueError, "Inconsistent JSON"):
            checks.check_exports(files, self.base, assets)

    def test_markdown_preserves_code_links_and_inline_images(self):
        html = ('<article><div class="prose"><pre tabindex="0"><code>a &lt; b\n</code></pre>'
                '<a href="/new-blog/archive/">Archive</a><img loading="lazy" src="photo.jpg"></div></article>')
        text = f"a < b\n[Archive]({self.base}archive/)\n![Photo]({self.base}post/photo.jpg)"
        checks.check_body(html, text, self.base + "post/")
        for part in ("a < b", "archive/", "post/photo.jpg"):
            with self.subTest(part=part), self.assertRaisesRegex(ValueError, "Markdown lost"):
                checks.check_body(html, text.replace(part, ""), self.base + "post/")
