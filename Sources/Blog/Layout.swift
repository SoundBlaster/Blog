import Foundation
import SiteCore

struct Layout {
  let base: BasePath
  let live: Bool
  static let arrow: HTML =
    #"<svg class="arrow" aria-hidden="true" viewBox="0 0 24 24"><path d="M3 12h17m-7-7 7 7-7 7"/></svg>"#
  static let search: HTML =
    #"<svg aria-hidden="true" viewBox="0 0 24 24"><circle cx="10.7" cy="10.7" r="7.4"/><path d="m16.4 16.4 5 5"/></svg>"#
  static let moon: HTML =
    #"<svg aria-hidden="true" viewBox="0 0 24 24"><path d="M21 13A9.15 9.15 0 0 1 11 3a9.2 9.2 0 1 0 10 10Z"/></svg>"#
  static let sun: HTML =
    #"<svg aria-hidden="true" viewBox="0 0 24 24"><circle cx="12" cy="12" r="4"/><path d="M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1.5 1.5m11 11L19 19M5 19l1.5-1.5m11-11L19 5"/></svg>"#

  func document(
    _ title: String, active: String, description: String = "", article: Article? = nil,
    @HTMLBuilder main: () -> HTML
  ) -> HTML {
    let brand = Publication.author
    let fullTitle = title.isEmpty ? brand : title + " — " + brand
    let nav = [("/", "Главная"), ("/archive/", "Архив"), ("/projects/", "Проекты")]
    let extra =
      article.map { item in
        HTML {
          if item.has("style.css") {
            "<link rel=\"stylesheet\" href=\"\(base(item.route))style.css\">"
          }
          if item.has("page.js") {
            "<script type=\"module\" src=\"\(base(item.route))page.js\"></script>"
          }
        }
      } ?? ""
    return HTML {
      """
      <!doctype html>
      <html lang="\(article?.language ?? "ru")" data-base="\(base.prefix)">
      <head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
      <title>\(fullTitle)</title><meta name="description" content="\(description.isEmpty ? fullTitle : description)">
      <link rel="icon" type="image/svg+xml" href="\(base("/assets/mark.svg"))">
      <link rel="stylesheet" href="\(base("/assets/blog.css"))">
      <script src="\(base("/assets/theme.js"))"></script>
      <script defer src="\(base("/assets/blog.js"))"></script>
      \(extra)
      """
      if live { "<script defer src=\"\(base("/live.js"))\"></script>" }
      """
      </head>
      <body id="top"><a class="skip" href="#main">К содержанию</a>
      <header class="wrap mast">
      <a class="brand" href="\(base("/"))">\(brand)</a>
      <nav aria-label="Основная навигация">
      """
      for (path, name) in nav {
        let current: HTML = active == path ? " aria-current=\"page\"" : ""
        "<a href=\"\(base(path))\"\(current)>\(name)</a>"
      }
      """
      </nav><div class="tools">
      <button hidden data-search aria-label="Поиск по блогу" aria-keyshortcuts="Meta+k Control+k" title="Поиск (⌘ K)">\(Self.search)</button>
      <button hidden data-theme-switch aria-label="Сменить тему">\(Self.moon)\(Self.sun)</button>
      </div></header>
      <main id="main">\(main())</main>
      <footer class="wrap foot"><span>© Егор Меркушев</span>
      <a href="\(base("/rss.xml"))">RSS</a>
      <a href="https://github.com/SoundBlaster">GitHub ↗</a>
      <a href="#top">Наверх ↑</a></footer>
      <dialog id="search" aria-label="Поиск по блогу">
      <form method="dialog">\(Self.search)<input type="search" aria-label="Поисковый запрос" placeholder="Найти статью или проект" autocomplete="off" autofocus>
      <button aria-label="Закрыть поиск">Esc</button></form>
      <div class="results" aria-live="polite"></div></dialog>
      </body></html>
      """
    }
  }

  func meta(_ article: Article, compact: Bool = false) -> HTML {
    HTML {
      "<div class=\"meta\"><span class=\"topic\">\(article.topic)</span>"
      "<time datetime=\"\(article.date)\">\(article.dateLabel)</time>"
      if !compact {
        "<span>\(article.minutes) мин чтения</span>"
      }
      "</div>"
    }
  }

  func cover(_ article: Article) -> HTML {
    guard let file = article.cover else { return "" }
    return "<img class=\"cover\" src=\"\(base(article.route + file))\" alt=\"\">"
  }

  func row(_ article: Article) -> HTML {
    """
    <a class="row" href="\(base(article.route))">
    <time datetime="\(article.date)">\(article.dateLabel)</time>
    <span>\(article.title)</span><small>\(article.topic)</small>\(Self.arrow)</a>
    """
  }
}

extension Article {
  func has(_ name: String) -> Bool {
    FileManager.default.fileExists(atPath: folder.appendingPathComponent(name).path)
  }
}
