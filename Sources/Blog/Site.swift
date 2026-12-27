import Foundation
import SiteCore

struct Blog {
  let root: URL
  let publication: Publication
  var projects: [Project] = Project.all
  private var preview: Bool { publication.mode == .preview }
  private var base: BasePath { publication.base }

  func makeSite() throws -> Site {
    var site = Site(base: base)
    let live = preview && ProcessInfo.processInfo.environment["BLOG_WATCH"] == "1"
    let layout = Layout(base: base, live: live)
    if live {
      try site.add("/live.js", data: Data(contentsOf: root.appendingPathComponent("Tools/live.js")))
      try site.add("/revision.txt", data: Data(UUID().uuidString.utf8))
    }
    try site.copyAssets(from: root.appendingPathComponent("Public"))
    let folders = try FileManager.default.contentsOfDirectory(
      at: root.appendingPathComponent("Content/Articles"),
      includingPropertiesForKeys: [.isSymbolicLinkKey], options: [.skipsHiddenFiles])
    var items = try folders.compactMap { folder -> Article? in
      guard try folder.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink != true else {
        throw SiteError("Символическая ссылка: \(folder.path)")
      }
      return try Article.load(folder, base: base, preview: preview)
    }
    let solar = preview ? try SolarEssay.read(from: root, base: base) : nil
    if let solar { items.append(solar.article) }
    items.sort { $0.date == $1.date ? $0.route < $1.route : $0.date > $1.date }
    let posts = items.filter { !$0.isPage }
    let pages = items.filter(\.isPage)
    guard
      let feature = solar?.article
        ?? posts.first(where: { $0.route == "/2025/08/15/0al-zero-trust-agents-layer/" })
        ?? posts.first
    else { throw SiteError("В блоге нет статей") }
    try site.add(layout.home(feature: feature, posts: posts))
    try site.add(layout.archive(posts))
    try site.add(layout.projects(pages, catalog: projects))
    let legacy = publication.mode == .production ? try WordPress.load(from: root) : nil
    try legacy?.addCollections(to: &site, layout: layout, posts: posts)
    for project in projects {
      try project.generate(in: &site, root: root)
    }
    var previous: Article?
    for item in items.reversed() {
      try site.copyAssets(from: item.folder, to: item.route)
      if let solar, item.route == solar.article.route {
        try site.add(solar.page(layout: layout))
      } else {
        try site.add(layout.article(item, next: item.isPage ? nil : previous))
      }
      if !item.isPage { previous = item }
    }
    let results =
      items.map {
        [
          "title": $0.title, "hint": "\($0.topic) · \($0.year)", "href": base($0.route),
          "summary": $0.summary,
        ]
      }
      + projects.map {
        ["title": $0.name, "hint": "Проект", "href": $0.href(base), "summary": $0.summary]
      }
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    try site.add("/search.json", data: encoder.encode(results))
    try publication.addDiscovery(
      to: &site, items: items, feature: feature, projects: projects,
      feedIDs: legacy?.guids ?? [:])
    return site
  }
}
