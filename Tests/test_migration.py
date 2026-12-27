from email.message import Message
from pathlib import Path
import re
import unittest
from unittest.mock import MagicMock, call, patch
from urllib.parse import quote

from Tools import deploy, hosting, production


class MigrationTests(unittest.TestCase):
    def test_no_hidden_wordpress_payload_or_active_code_in_image_allowlist(self):
        images = production.media_inventory()
        self.assertEqual(len(images), 145)
        self.assertFalse(any("/." in p or "\\" in p for p in images))
        for path in ["wp-config.php", "wp-content/uploads/2020/02/secret.php",
                     "wp-content/uploads/2020/01/../leak.jpg", "wp-content/uploads/2020/01/.env.jpg"]:
            with self.subTest(path=path), patch.object(production.json, "loads", return_value={path: "a"*64}):
                with self.assertRaises(ValueError):
                    production.media_inventory()

    def test_aliases_and_feed_ids_survive_the_migration(self):
        pages = production.routes()
        catalog = production.catalog()
        self.assertEqual(len(catalog["guids"]), 54)
        self.assertEqual(len(catalog["collections"]), 68)
        self.assertEqual(len(dict(production.aliases())), 54)
        for key, guid in catalog["guids"].items():
            post = int(key[3:])
            self.assertIn(post, pages)
            self.assertTrue(guid.endswith("?p=" + str(post)))
        for group in catalog["collections"]:
            self.assertTrue(set(group["posts"]) <= pages.keys())

    def test_redirects_are_confined_to_encoded_public_routes(self):
        rules = production.rules().decode()
        self.assertNotIn("noindex", rules)
        self.assertIn(quote(production.routes()[1]).replace("%", r"\%"), rules)
        for line in rules.splitlines():
            if line.startswith("RewriteRule") and "[R=" in line:
                target = line.split()[2]
                self.assertTrue(target.startswith(production.ORIGIN))
                self.assertIsNone(re.search(r"(?<!\\)%[0-9]", target))
                self.assertNotIn("new-blog/", target)
        self.assertIn("/rss.xml ", rules)
        self.assertIn("/sitemap.xml ", rules)

    def test_rollback_preserves_the_new_site(self):
        client = MagicMock()
        with patch.object(hosting, "connect") as connect, patch.object(hosting, "require_wordpress"), \
             patch.object(hosting, "require_static"), patch.object(hosting, "listing", return_value={"egormerkushev.ru": ()}):
            connect.return_value.__enter__.return_value = client
            hosting.rollback(production.MARKER)
        self.assertEqual(client.rename.call_args_list, [
            call(hosting.LIVE, hosting.PARKED), call(hosting.BACKUP, hosting.LIVE)])
        client.delete.assert_not_called()

    def test_failed_promotion_restores_wordpress_immediately(self):
        client = MagicMock()
        client.rename.side_effect = [None, PermissionError("denied"), None]
        with patch.object(hosting, "listing", return_value={"www": ()}):
            with self.assertRaises(PermissionError):
                hosting.swap(client, "/candidate", hosting.BACKUP)
        self.assertEqual(client.rename.call_args_list, [
            call(hosting.LIVE, hosting.BACKUP), call("/candidate", hosting.LIVE),
            call(hosting.BACKUP, hosting.LIVE)])

    def test_existing_backup_blocks_the_first_rename(self):
        client = MagicMock()
        with patch.object(hosting, "listing", return_value={hosting.BACKUP[1:]: ()}):
            with self.assertRaises(ValueError):
                hosting.swap(client, "/candidate", hosting.BACKUP)
        client.rename.assert_not_called()

    def test_lost_reply_after_moving_wordpress_uses_a_fresh_connection(self):
        client = MagicMock()
        client.rename.side_effect = EOFError()
        with patch.object(hosting, "connect") as connect, patch.object(hosting, "listing", return_value={}):
            with self.assertRaises(EOFError):
                hosting.swap(client, "/candidate", hosting.BACKUP)
            connect.return_value.__enter__.return_value.rename.assert_called_once_with(hosting.BACKUP, hosting.LIVE)

    def test_unexpected_wp_file_blocks_cutover(self):
        with patch.object(hosting, "listing", return_value=dict.fromkeys(hosting.WP_FILES | {"extra"})):
            with self.assertRaises(ValueError):
                hosting.require_wordpress(MagicMock())

    def test_wp_cannot_be_mistaken_for_production(self):
        with patch.object(hosting, "listing", return_value=dict.fromkeys(hosting.WP_FILES)):
            with self.assertRaises(ValueError):
                hosting.require_static(MagicMock(), production.MARKER)

    @patch.object(deploy, "PRODUCTION", True)
    def test_production_does_not_inherit_staging_robots(self):
        for name, mime in (("article.md", "text/markdown; charset=utf-8"), ("robots.txt", "text/plain; charset=utf-8"),
                           ("index.html", "text/html"), ("sitemap.xml", "application/xml")):
            headers = Message()
            headers["Content-Type"] = mime
            deploy.verify_headers(Path(name), headers)
            headers["X-Robots-Tag"] = "noindex, nofollow"
            with self.assertRaisesRegex(RuntimeError, "indexing"):
                deploy.verify_headers(Path(name), headers)
