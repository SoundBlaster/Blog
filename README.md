# Egor Merkushev’s blog

[Published blog](https://egormerkushev.ru/new-blog/) · [Archive](https://egormerkushev.ru/new-blog/archive/) · [Projects](https://egormerkushev.ru/new-blog/projects/) · [GitHub Actions](https://github.com/SoundBlaster/Blog/actions/workflows/blog.yml)

Swift turns Markdown, custom page layouts and local assets into a static website. The host serves pages, media and machine-readable exports from `/new-blog/`. WordPress still serves the main domain independently.

## Build from a clean checkout

Use Swift 6.2 or later and Python 3.10 or later for the artifact checks. [Package.resolved](Package.resolved) pins the build dependencies. The build runs from the repository root without a database, private manuscripts or hosting credentials.

```sh
export BLOG_BUILD_ROOT="$PWD/.build/blog-output"
swift test --force-resolved-versions
swift run blog check
swift run blog build --mode staging
python3 Tools/check_site.py staging "$BLOG_BUILD_ROOT/release/public/new-blog" --content Content/Articles
python3 -m http.server 8789 --bind 127.0.0.1 --directory "$BLOG_BUILD_ROOT/release/public"
```

Open [the local release](http://127.0.0.1:8789/new-blog/). The generator checks for duplicate routes, broken local HTML and CSS links, and missing anchors before replacing the output. It leaves the previous build in place if validation fails.

## Publication modes

The [publication settings](Sources/Blog/Publication.swift) choose the URL base, indexing policy and output directory. Paths below are relative to `BLOG_BUILD_ROOT`. Running `blog build` without a mode selects staging.

| Mode | Output | Visibility | Discovery |
| --- | --- | --- | --- |
| `preview` | `preview/public/new-blog/` | Local drafts and optional manuscript. HTML has `noindex,nofollow`. | Local RSS, Markdown and JSON |
| `staging` | `release/public/new-blog/` | Published content only. HTML has `noindex,nofollow`. | RSS, Markdown, JSON and `llms.txt` under `/new-blog/` |
| `production` | `production/public/` | Published content with URLs at the domain root. HTML allows indexing. | Adds [robots.txt](https://www.rfc-editor.org/rfc/rfc9309) and an [XML sitemap](https://www.sitemaps.org/protocol.html) of canonical HTML pages |

**Only staging is deployed.** CI builds production to check the future root layout. WordPress still controls the live domain's `/robots.txt` and sitemap. A robots file in a subdirectory cannot control crawling of that directory. An HTML robots directive offers no access control. Anyone can fetch staging pages and their linked exports.

The staging directory has its own [Apache configuration](Tools/staging.htaccess), installed once via ISPmanager as `/www/egormerkushev.ru/new-blog/.htaccess`. It declares [UTF-8](https://httpd.apache.org/docs/current/mod/mod_mime.html#addcharset) for Markdown and plain text, and sets `X-Robots-Tag: noindex, nofollow` on Markdown, text, JSON and XML. Restore this file when provisioning a fresh staging directory. Keep it out of the domain root. The deployment archive excludes dotfiles and leaves the server configuration in place.

Each page gets a self-referencing canonical URL, a description, [Open Graph](https://ogp.me/) metadata and JSON-LD. Articles use [BlogPosting](https://schema.org/BlogPosting) with a [Person](https://schema.org/Person) author, publication date and topic. Standalone project pages keep their custom metadata, with site URLs in the head adapted to the build. The [default share image](Public/assets/social.png) is a 1200 × 630 capture of [the local card template](Tools/social-card.html).

## Feeds and agent access

- [RSS](https://egormerkushev.ru/new-blog/rss.xml) lists posts in reverse chronological order. Its [RSS 2.0](https://www.rssboard.org/rss-specification) items contain a summary and a permalink. Dates use midnight UTC because articles only store the calendar date.
- [llms.txt](https://egormerkushev.ru/new-blog/llms.txt) follows the [llms.txt proposal](https://llmstxt.org/) and links to the archive, exports and projects.
- [articles.json](https://egormerkushev.ru/new-blog/articles.json) is a JSON array of articles and editorial pages. Each record contains `title`, `summary`, `date`, `author`, `language`, `topic`, `kind`, `url`, `markdownURL`, `jsonURL` and an optional `cover`.
- A post's [article.md](https://egormerkushev.ru/new-blog/2025/08/15/0al-zero-trust-agents-layer/article.md) contains its heading, byline, date, topic, permalink and body with absolute links. [article.json](https://egormerkushev.ru/new-blog/2025/08/15/0al-zero-trust-agents-layer/article.json) adds the same text as `markdown` to the index record. Both formats are discoverable through `rel="alternate"` links in the HTML head. The generator omits source front matter.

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
language: en
summary: Building static pages with Swift.
draft: true
---

Start with the [archive](/archive/).

## First steps

Here is a diagram stored next to this article.

![Build diagram](diagram.svg)
```

- Use paths relative to the site root. The generator adds `/new-blog` to Markdown destinations that start with `/`.
- Set `language` to `ru` (default) or `en`. Supply a short `summary` for search, link previews and feeds. If omitted, the generator extracts a short passage from the body.
- Store media alongside the article. Add `cover: cover.webp` to use a cover image. An adjacent `style.css` or `page.js` loads only on this page.
- Set `kind: page` to list an entry under Projects instead of the chronological archive.
- Remove `draft: true` when the article and its assets are ready for publication.

**This repository is public.** A draft flag excludes a page from release builds. Anyone can read a draft committed to Git. Keep private material under the ignored `Preview/` directory or outside the checkout. Never commit database dumps, hosting credentials or WordPress backups.

## Design a page

[SiteCore](Sources/SiteCore) handles Markdown, HTML interpolation, URLs, validation and file output. [Blog](Sources/Blog) owns the editorial choices and page design.

1. For a standard [article](Content/Articles/wp-451/article.md), edit the shared layout in [Pages.swift](Sources/Blog/Pages.swift) and the typography in [blog.css](Public/assets/blog.css).
2. For a custom page, register a Swift `Page` in [Site.swift](Sources/Blog/Site.swift). [SolarEssay.swift](Sources/Blog/SolarEssay.swift) builds a table of contents and inserts an interactive example after a particular section. The manuscript and assets stay in the author's local preview.
3. For a project with its own design, register a `ProjectSite` in the [project catalog](Sources/Blog/Projects/Project.swift). The catalog also feeds the project listing, search, social previews and `llms.txt`. External entries such as SpecGraph can point directly to a repository.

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

### Build a project site

The [project renderers](Sources/Blog/Projects) produce static pages. A project owns its navigation, typography, language switching and interactions. The blog supplies the URL prefix and publication metadata. Each project's [content folder](Content/Projects) holds its Markdown documents and public assets.

| Project | What to reuse | Published paths under the project route |
| --- | --- | --- |
| [BuildHunter](Sources/Blog/Projects/BuildHunter.swift) | Shared navigation and a legacy icon URL | `/buildhunter/`, `support/`, `privacy/` |
| [Endless Answers](Sources/Blog/Projects/EndlessAnswers.swift) | A small bilingual landing page with feature cards | `/8ball/`, `support/`, `privacy/` |
| [Funny Kids Poems 2](Sources/Blog/Projects/FunnyKidsPoems.swift) | One policy page with two language anchors | `/fkpm2/`, `privacy.html` |
| [Dreams](Sources/Blog/Projects/Dreams.swift) | A video background, poster and reduced motion support | `/dreams/`, `support/`, `privacy/` |
| [MarkerMap](Sources/Blog/Projects/MarkerMap.swift) | Localized media, a dialog and bilingual FAQ disclosures | `/markermap/`, `support/`, `privacy/` |
| [7 of 10](Sources/Blog/Projects/SevenOfTen.swift) | Interactive compression demo and custom sharing metadata | `/7of10/`, `support/`, `privacy/` |
| [Voxel Race](Sources/Blog/Projects/VoxelRace.swift) | Distinct landing and information layouts | `/voxelrace/`, `support/`, `privacy/` |

1. Register the local route, renderer, icon and summary in `Project.all`. For an app, set `application` to describe it with [SoftwareApplication](https://schema.org/SoftwareApplication) on its homepage. The support and privacy pages use WebPage.
2. Return the homepage and its child pages from `pages(in:)`. The `context.page` helper takes a project-relative path, a title, a description and two Swift HTML builders for the head and body. Use `context.href("support/")` and `context.icon` for links. Keep relative links where JavaScript depends on their original spelling.
3. Store assets in `Content/Projects/<slug>/`. Use `try context.documents("privacy")` for a pair of `privacy.en.md` and `privacy.ru.md` documents. Heading IDs include the language. MarkerMap's support files use matching sequences of level-two questions and single-paragraph answers. Markdown sources stay out of the build. The generator rejects HTML files inside project folders.
4. Preserve old URLs and license notices when moving existing assets. Remove superseded pages from `Public/`. Extend the [project tests](Tests/SiteCoreTests/ProjectTests.swift) and check the generated routes, language selection and interactions under the staging prefix.

## Author’s Mac workflow

The optional [blog](blog) wrapper uses [Tools/paths.sh](Tools/paths.sh), the local `tb5-build-cache` helper and Docker Desktop. On other machines use the SwiftPM commands above.

```sh
./blog serve             # Build both versions and start Nginx
./blog watch             # Rebuild and reload the preview on edits
./blog new "My article" --slug my-article
./blog test
./blog check --preview
./blog check --mode production
./blog build --mode preview
./blog build --mode staging
./blog build --mode production  # Local verification only
./blog package           # Prepare an archive locally for ISPmanager
./blog stop
```

| Local URL | Directory under `BLOG_BUILD_ROOT` | Contents |
| --- | --- | --- |
| [Preview](http://127.0.0.1:8788/new-blog/) | `preview/public/new-blog/` | Drafts and the optional local essay |
| [Release](http://127.0.0.1:8789/new-blog/) | `release/public/new-blog/` | Publishable files only |

Watching updates only the preview. Run `./blog build` to refresh the release. Ctrl+C stops the watcher and leaves Nginx running. Stop Nginx and any [local WordPress instance](Documentation/WordPress.md) before disconnecting the external drive.

## Validate a release

Run `python3 -m unittest discover -s Tests -p 'test_*.py'` for the deployment and artifact checker tests. CI runs the Swift tests and builds all three modes in separate directories. [The artifact checker](Tools/check_site.py) parses the generated HTML, JSON, RSS and sitemap. It checks canonical URLs, images, indexing directives, article metadata and alternate links against the files in each tree. It compares exported routes to source publications, checks that code blocks and links survive Markdown export, and rejects draft assets, unexpected Markdown files and local preview references.

The workflow archives only `release/public/new-blog/`. The publish job runs the staging checks again after extraction and before touching the verified manifest or connecting to the host. When verifying changed exports over HTTPS, it checks the media type, robots directives and applicable charset on the same request that verifies the SHA-256 digest.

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

Uploads preserve remote files that are absent from the build. To withdraw an article, remove its previously published files separately. Reverting a commit and rebuilding restores changed files.

For manual recovery, `./blog package` creates `release/new-blog.tar.gz` with NFC-normalized filenames. The archive contains the site contents directly. Extract it **only inside `/www/egormerkushev.ru/new-blog/`**, remove the temporary archive, then check the blog and the WordPress homepage.

## License and content rights

The [Apache License 2.0](LICENSE) applies to the original software in this repository, including the Swift generator, build tools and page templates.

Egor Merkushev retains copyright in his articles, essays, photographs, illustrations and other original editorial material. These works are excluded from the software license. All rights reserved unless a specific work states otherwise. Please request permission before republishing them.

Third-party materials, logos, fonts and bundled project pages retain their respective licenses and attribution notices. [Onest](Public/assets/fonts/onest-OFL.txt) and [Source Serif 4](Public/assets/fonts/source-serif-4-OFL.txt) are distributed under the SIL Open Font License 1.1. Build dependencies include [swift-markdown](https://github.com/swiftlang/swift-markdown/blob/0.9.0/LICENSE.txt), [swift-argument-parser](https://github.com/apple/swift-argument-parser/blob/1.8.2/LICENSE.txt) and [swift-cmark](https://github.com/swiftlang/swift-cmark/blob/0.9.0/COPYING).
