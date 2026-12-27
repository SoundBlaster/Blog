import Foundation
import SiteCore

struct Project: Sendable {
  let route, name, icon, summary: String
  var site: (any ProjectSite)?
  var application: (platform: String, category: String)?
  var legacyIcon: String?

  func href(_ base: BasePath) -> String {
    route.hasPrefix("https://") ? route : base(route)
  }

  static let all = [
    Project(
      route: "https://github.com/0al-spec/SpecGraph", name: "SpecGraph",
      icon: "/assets/specgraph.svg?v=2",
      summary: "От замысла продукта к графу проверяемых спецификаций. GitHub ↗"),
    Project(
      route: "/buildhunter/", name: "BuildHunter", icon: "/assets/buildhunter.png",
      summary: "Поиск кэшей и артефактов сборки на Mac.", site: BuildHunter(),
      application: ("macOS", "DeveloperApplication"), legacyIcon: "assets/icon.png"),
    Project(
      route: "/markermap/", name: "MarkerMap", icon: "/markermap/media/icon.png",
      summary: "Сортировка маркеров по цвету с помощью фотографии.", site: MarkerMap(),
      application: ("iOS, iPadOS, macOS", "DesignApplication")),
    Project(
      route: "/7of10/", name: "7 из 10", icon: "/7of10/assets/apple-touch-icon.png",
      summary: "Сжатие фотографий на iPhone и iPad.", site: SevenOfTen(),
      application: ("iOS, iPadOS", "PhotographyApplication")),
    Project(
      route: "/dreams/", name: "Dreams", icon: "/dreams/assets/dreams-icon.png",
      summary: "Цифровой дождь для Apple TV.", site: Dreams(),
      application: ("tvOS, macOS", "EntertainmentApplication")),
    Project(
      route: "/voxelrace/", name: "Voxel Race", icon: "/voxelrace/assets/app-icon.png",
      summary: "Гонки в воксельном мире.", site: VoxelRace(),
      application: ("iOS, iPadOS", "GameApplication")),
    Project(
      route: "/fkpm2/", name: "Потешки 2", icon: "/fkpm2/assets/icon.png",
      summary: "Сборник детских стихов и потешек.", site: FunnyKidsPoems(),
      application: ("iOS, iPadOS", "EntertainmentApplication")),
    Project(
      route: "/8ball/", name: "Endless Answers", icon: "/8ball/assets/oracle.png",
      summary: "Шар предсказаний.", site: EndlessAnswers(),
      application: ("iOS", "EntertainmentApplication")),
  ]
}

/// The catalog owns the route. Each project owns its visual design.
protocol ProjectSite: Sendable {
  func pages(in context: ProjectContext) throws -> [Page]
}

struct ProjectContext {
  let project: Project
  let base: BasePath
  let folder: URL

  var icon: String { base(project.icon) }
  func href(_ relative: String = "") -> String { base(project.route + relative) }

  /// Keep the project in charge of its layout. Publication supplies canonical and sharing tags.
  func page(
    _ path: String = "", title: String, description: String, language: String = "en",
    viewport: String = "width=device-width, initial-scale=1",
    htmlAttributes: HTML = "", bodyAttributes: HTML = "",
    @HTMLBuilder head: () -> HTML, @HTMLBuilder body: () -> HTML
  ) -> Page {
    Page(project.route + path) {
      """
      <!doctype html>
      <html lang="\(language)"\(htmlAttributes)>
      <head>
        <meta charset="utf-8">
        <meta name="viewport" content="\(viewport)">
        <title>\(title)</title>
        <meta name="description" content="\(description)">
        \(head())
      </head>
      <body\(bodyAttributes)>
      \(body())
      </body>
      </html>
      """
    }
  }

  func source(_ name: String, language: String) throws -> String {
    let file = folder.appendingPathComponent("\(name).\(language).md")
    let source = try String(contentsOf: file, encoding: .utf8)
    guard !source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      throw SiteError("Empty project document: \(file.lastPathComponent)")
    }
    return source
  }

  func document(_ name: String, language: String) throws -> HTML {
    try ArticleBody(
      source(name, language: language), base: base, sectionIDPrefix: language + "-", style: .project
    ).html
  }

  func documents(_ name: String) throws -> (en: HTML, ru: HTML) {
    try (document(name, language: "en"), document(name, language: "ru"))
  }
}

extension Project {
  func generate(in output: inout Site, root: URL) throws {
    guard let site else { return }
    try BasePath.validate(route: route)
    let folder = root.appendingPathComponent("Content/Projects")
      .appendingPathComponent(String(route.dropFirst()))
    let context = ProjectContext(project: self, base: output.base, folder: folder)
    try output.copyAssets(from: folder, to: route, allowHTML: false)
    if let legacyIcon {
      try output.addAlias(route + legacyIcon, for: icon)
    }
    let pages = try site.pages(in: context)
    guard pages.contains(where: { $0.route == route }) else {
      throw SiteError("Missing project homepage: \(route)")
    }
    for page in pages {
      guard page.route.hasPrefix(route) else {
        throw SiteError("Page outside \(route): \(page.route)")
      }
      try output.add(page)
    }
  }
}
