"""Prepare only the contents of /new-blog/ for ISPmanager. No network access."""
import os
import tarfile
import tempfile
import unicodedata
from pathlib import Path


def package(release):
    site = release / "public/new-blog"
    files = {}
    for source in site.rglob("*"):
        relative = source.relative_to(site)
        if source.is_symlink() or any(part.startswith(".") for part in relative.parts):
            raise ValueError(f"Unexpected release entry: {relative}")
        if source.is_file():
            # macOS can return decomposed filenames. Linux looks up exact URL bytes.
            name = unicodedata.normalize("NFC", relative.as_posix())
            if name in files:
                raise ValueError(f"Duplicate after Unicode normalization: {name}")
            files[name] = source

    if "index.html" not in files or "search.json" not in files:
        raise ValueError("Incomplete release")
    target = release / "new-blog.tar.gz"
    with tempfile.TemporaryDirectory(dir=release) as work:
        output = Path(work) / target.name
        with tarfile.open(output, "w:gz", format=tarfile.GNU_FORMAT, encoding="utf-8") as archive:
            for name in sorted(files, key=lambda path: (path == "index.html", path)):
                source = files[name]
                entry = tarfile.TarInfo(name)
                entry.size = source.stat().st_size
                entry.mode = 0o644
                entry.mtime = int(source.stat().st_mtime)
                with source.open("rb") as content:
                    archive.addfile(entry, content)
        output.replace(target)
    return target


if __name__ == "__main__":
    print(package(Path(os.environ["BLOG_BUILD_ROOT"]) / "release"))
