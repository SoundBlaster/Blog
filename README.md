# Egor Merkushev’s blog

[Published blog](https://egormerkushev.ru/new-blog/) · [Archive](https://egormerkushev.ru/new-blog/archive/) · [Projects](https://egormerkushev.ru/new-blog/projects/) · [GitHub Actions](https://github.com/SoundBlaster/Blog/actions/workflows/blog.yml)

Swift turns Markdown, custom page layouts and local assets into a static website. The host serves HTML, CSS, JavaScript and media from `/new-blog/`. WordPress still serves the main domain independently.

## Build from a clean checkout

Use Swift 6.2 or later. [Package.resolved](Package.resolved) pins the build dependencies. The build runs from the repository root without a database, private manuscripts or hosting credentials.

```sh
export BLOG_BUILD_ROOT="$PWD/.build/blog-output"
swift test --force-resolved-versions
swift run blog check
swift run blog build
python3 -m http.server 8789 --bind 127.0.0.1 --directory "$BLOG_BUILD_ROOT/release/public"
```

Open [the local release](http://127.0.0.1:8789/new-blog/). The generator checks for duplicate routes, broken local HTML and CSS links, and missing anchors before replacing the output. It leaves the previous build in place if validation fails.

## Write an article

```sh
swift run blog new "How the blog works" --slug making-of
```

Edit `Content/Articles/making-of/article.md`. The header accepts one plain value per line. Only `title`, `date` and `path` are required. Quoting and nested YAML structures are unsupported.

```markdown
---
title: How the blog works
date: 2026-12-27
path: /making-of/
topic: Engineering
summary: Building static pages with Swift.
draft: true
---

Start with the [archive](/archive/).

## First steps

Here is a diagram stored next to this article.

![Build diagram](diagram.svg)
```

- Use paths relative to the site root. The generator adds `/new-blog` to Markdown destinations that start with `/`.
- Store media alongside the article. Add `cover: cover.webp` to use a cover image. An adjacent `style.css` or `page.js` loads only on this page.
- Set `kind: page` to list an entry under Projects instead of the chronological archive.
- Remove `draft: true` when the article and its assets are ready for publication.

**This repository is public.** A draft flag excludes a page from release builds. Anyone can read a draft committed to Git. Keep private material under the ignored `Preview/` directory or outside the checkout. Never commit database dumps, hosting credentials or WordPress backups.

## Design a page

[SiteCore](Sources/SiteCore) handles Markdown, HTML interpolation, URLs, validation and file output. [Blog](Sources/Blog) owns the editorial choices and page design.

1. For a standard [article](Content/Articles/wp-451/article.md), edit the shared layout in [Pages.swift](Sources/Blog/Pages.swift) and the typography in [blog.css](Public/assets/blog.css).
2. For a custom page, register a Swift `Page` in [Site.swift](Sources/Blog/Site.swift). [SolarEssay.swift](Sources/Blog/SolarEssay.swift) builds a table of contents and inserts an interactive example after a particular section. The manuscript and assets stay in the author's local preview.
3. For a standalone landing page, put self-contained HTML and relative assets in `Public/<name>/`. See [MarkerMap](Public/markermap/index.html). Add a record to `Project.all` for the catalog and search index.

For example, inside `Blog.makeSite()` you can reuse the navigation, theme and search.

```swift
let title = "Studio"
try site.add(Page("/studio/") {
  layout.document(title, active: "") {
    "<h1>\(title)</h1>"
    "<a href=\"\(base("/archive/"))\">Archive</a>"
  }
})
```

A page can also supply its own complete HTML document. Interpolated strings are escaped. Reserve `HTML(raw:)` for trusted markup.

## Author’s Mac workflow

The optional [blog](blog) wrapper uses [Tools/paths.sh](Tools/paths.sh), the local `tb5-build-cache` helper and Docker Desktop. On other machines use the SwiftPM commands above.

```sh
./blog serve             # Build both versions and start Nginx
./blog watch             # Rebuild and reload the preview on edits
./blog new "My article" --slug my-article
./blog test
./blog check --preview
./blog check --base-path /
./blog build --preview
./blog build
./blog package           # Prepare an archive locally for ISPmanager
./blog stop
```

| Local URL | Directory under `BLOG_BUILD_ROOT` | Contents |
| --- | --- | --- |
| [Preview](http://127.0.0.1:8788/new-blog/) | `preview/public/new-blog/` | Drafts and the optional local essay |
| [Release](http://127.0.0.1:8789/new-blog/) | `release/public/new-blog/` | Publishable files only |

Watching updates only the preview. Run `./blog build` to refresh the release. Ctrl+C stops the watcher and leaves Nginx running. Stop Nginx and any [local WordPress instance](Documentation/WordPress.md) before disconnecting the external drive.

## Deploy to REG.RU

[The workflow](.github/workflows/blog.yml) tests and builds changes on pull requests. Only pushes to `main` and manual runs on `main` can publish. The deployment job receives the tested release archive and uses explicit FTPS with certificate verification. Each run builds the entire site. [The deployment script](Tools/deploy.py) compares each file’s SHA-256 digest with the [verified manifest](https://github.com/SoundBlaster/Blog/blob/deploy-state/manifest.json) on the separate `deploy-state` branch. Only new and changed files are uploaded and checked over HTTPS. An identical build skips FTPS and HTTPS entirely.

Before uploading, the workflow removes affected entries from the manifest. It restores them only after all changed URLs serve the expected bytes. A failed upload or verification therefore retries on the next run, even after a revert. The publish job needs `contents: write` to update the manifest. Keep `deploy-state` separate from `main`.

Changes made directly on the hosting server cannot be detected by comparing builds. To repair a file, remove its entry from the manifest and run the workflow on `main`. If the manifest cannot be read, publishing stops.

The GitHub environment `FTP` is restricted to branch `main`. Configure these values in the environment settings.

| Type | Name | Value |
| --- | --- | --- |
| Variable | `FTP_HOST` | `server209.hosting.reg.ru` |
| Variable | `FTP_PORT` | `21` |
| Variable | `FTP_USER` | Hosting account name |
| Variable | `FTP_REMOTE_ROOT` | `/www/egormerkushev.ru/new-blog` |
| Secret | `FTP_PASSWORD` | Password for that account |

Uploads preserve remote files that are absent from the build. To withdraw an article, remove its previously published files separately. Reverting a commit and rebuilding restores changed files. The shared layout uses `noindex,nofollow` during the WordPress transition. Existing project landing pages retain their canonical URLs.

For manual recovery, `./blog package` creates `release/new-blog.tar.gz` with NFC-normalized filenames. The archive contains the site contents directly. Extract it **only inside `/www/egormerkushev.ru/new-blog/`**, remove the temporary archive, then check the blog and the WordPress homepage.

## License and content rights

The [Apache License 2.0](LICENSE) applies to the original software in this repository, including the Swift generator, build tools and page templates.

Egor Merkushev retains copyright in his articles, essays, photographs, illustrations and other original editorial material. These works are excluded from the software license. All rights reserved unless a specific work states otherwise. Please request permission before republishing them.

Third-party materials, logos, fonts and bundled project pages retain their respective licenses and attribution notices. [Onest](Public/assets/fonts/onest-OFL.txt) and [Source Serif 4](Public/assets/fonts/source-serif-4-OFL.txt) are distributed under the SIL Open Font License 1.1. Build dependencies include [swift-markdown](https://github.com/swiftlang/swift-markdown/blob/0.9.0/LICENSE.txt), [swift-argument-parser](https://github.com/apple/swift-argument-parser/blob/1.8.2/LICENSE.txt) and [swift-cmark](https://github.com/swiftlang/swift-cmark/blob/0.9.0/COPYING).
