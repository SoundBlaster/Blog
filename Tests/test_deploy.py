import json
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import MagicMock, patch

from Tools import deploy


class DeploymentTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.addCleanup(os.chdir, Path.cwd())
        os.chdir(directory.name)
        self.site = Path("site")
        self.site.mkdir()
        self.index = self.site / "index.html"
        self.index.write_bytes(b"one")
        (self.site / "shared.css").write_bytes(b"css")
        self.previous = deploy.inventory(self.site)

    def test_unchanged_content_ignores_timestamps(self):
        self.index.touch()
        current, trusted, names = deploy.plan(self.site, Path("delta"), self.previous)
        self.assertEqual(current, trusted)
        self.assertEqual(names, [])
        with patch.object(deploy.subprocess, "check_output") as api:
            self.assertEqual(deploy.save(current, "sha", trusted, "test"), "sha")
            api.assert_not_called()

    def test_new_and_same_size_changed_files_only(self):
        self.index.write_bytes(b"two")
        (self.site / "post").mkdir()
        (self.site / "post/index.html").write_bytes(b"new")
        current, trusted, names = deploy.plan(self.site, Path("delta"), self.previous)
        self.assertEqual(names, ["index.html", "post/index.html"])
        self.assertEqual(set(trusted), {"shared.css"})
        self.assertEqual(deploy.inventory(Path("delta")), {n: current[n] for n in names})

    def test_removed_file_leaves_manifest_without_upload(self):
        (self.site / "shared.css").unlink()
        current, trusted, names = deploy.plan(self.site, Path("delta"), self.previous)
        self.assertEqual(names, [])
        self.assertEqual(current, trusted)
        self.assertNotIn("shared.css", trusted)

    def test_revert_after_partial_upload_is_retried(self):
        self.index.write_bytes(b"two")
        _, trusted, _ = deploy.plan(self.site, Path("delta"), self.previous)
        self.index.write_bytes(b"one")
        _, _, names = deploy.plan(self.site, Path("retry"), trusted)
        self.assertEqual(names, ["index.html"])

    def test_no_confirmation_after_failed_verification(self):
        Path("plan.json").write_text(json.dumps([self.previous, {}, ["index.html"], "sha"]))
        with patch.object(deploy, "save") as save, patch.object(deploy, "verify", side_effect=OSError):
            with self.assertRaises(OSError):
                deploy.finish()
            save.assert_not_called()

    def test_only_changed_routes_are_checked(self):
        trusted = {"shared.css": self.previous["shared.css"]}
        Path("plan.json").write_text(json.dumps([self.previous, trusted, ["index.html"], "sha"]))
        with patch.object(deploy, "save") as save, patch.object(deploy, "verify") as verify:
            deploy.finish()
            verify.assert_called_once_with("index.html", self.previous["index.html"])
            save.assert_called_once_with(trusted, "sha", self.previous, "Record verified blog files")

    def test_sha_and_utf8_url(self):
        response = MagicMock()
        response.url = deploy.SITE + "%D1%8F/"
        response.read.return_value = b"one"
        with patch.object(deploy, "urlopen") as request:
            request.return_value.__enter__.return_value = response
            deploy.verify("я/index.html", deploy.digest(b"one"))
            request.assert_called_once_with(response.url, timeout=45)
            with self.assertRaises(RuntimeError):
                deploy.verify("я/index.html", deploy.digest(b"two"))
