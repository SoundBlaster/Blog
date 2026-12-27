import Foundation
import SiteCore

struct SolarEssay {
  let article: Article
  let subtitle: String

  static let route = "/solar-democracy/"

  static func read(from root: URL, base: BasePath) throws -> SolarEssay? {
    let folder = root.appendingPathComponent("Preview/solar-democracy")
    guard FileManager.default.fileExists(atPath: folder.path) else { return nil }
    let source = try String(
      contentsOf: folder.appendingPathComponent("article.md"), encoding: .utf8)
    let pieces = source.components(separatedBy: "\n\n")
    guard pieces.count >= 3, pieces[0].hasPrefix("# ") else {
      throw SiteError("Ожидался заголовок рукописи")
    }
    let body = try ArticleBody(pieces.dropFirst(2).joined(separator: "\n\n"), base: base) {
      section in
      section.title.hasPrefix("5. ") ? delegation : ""
    }
    let article = Article(
      title: String(pieces[0].dropFirst(2)), date: "2026-12-14", route: route, topic: "Эссе",
      summary: try String(contentsOf: folder.appendingPathComponent("summary.md"), encoding: .utf8)
        .trimmingCharacters(in: .whitespacesAndNewlines),
      cover: "cover.webp", isPage: false,
      folder: folder, body: body)
    return SolarEssay(
      article: article, subtitle: pieces[1].trimmingCharacters(in: CharacterSet(charactersIn: "*")))
  }

  func page(layout: Layout) -> Page {
    let item = article
    return Page(item.route) {
      layout.document(item.title, active: "", description: item.summary, article: item) {
        """
        <article class="essay">
          <div class="essay-title wrap">\(layout.meta(item))<h1>\(item.title)</h1>
          <p>\(subtitle)</p></div>
          <div class="wrap panorama">\(layout.cover(item))</div>
          <div class="wrap book">
            <aside><nav aria-label="Оглавление"><strong>В этом эссе</strong>
        """
        for section in item.body.sections {
          "<a href=\"#\(section.id)\">\(section.title)</a>"
        }
        """
            </nav></aside>
            <div class="prose">\(item.body.html)</div>
          </div>
        </article>
        <a class="more" href="\(layout.base("/archive/"))">Все статьи \(Layout.arrow)</a>
        """
      }
    }
  }

  static let delegation: HTML = """
    <figure class="model" hidden>
      <figcaption>Сколько голосов у делегата?</figcaption>
      <p>В сообществе 10 000 человек. У каждого один голос. Измените долю участников, которые доверили свой голос одному представителю.</p>
      <svg viewBox="0 0 500 100" aria-hidden="true"></svg>
      <label for="share">Доля участников <output for="share" id="percent">25 %</output></label>
      <input id="share" type="range" min="0" max="100" value="25">
      <div>Голосов у делегата <output for="share" id="votes">2 500</output></div>
    </figure>
    """
}
