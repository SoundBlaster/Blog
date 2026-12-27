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
      summary: "Сортировка маркеров по цвету с помощью фотографии."),
    Project(
      route: "/7of10/", name: "7 из 10", icon: "/7of10/assets/apple-touch-icon.png",
      summary: "Сжатие фотографий на iPhone и iPad."),
    Project(
      route: "/dreams/", name: "Dreams", icon: "/dreams/assets/dreams-icon.png",
      summary: "Цифровой дождь для Apple TV."),
    Project(
      route: "/voxelrace/", name: "Voxel Race", icon: "/voxelrace/assets/app-icon.png",
      summary: "Гонки в воксельном мире."),
    Project(
      route: "/fkpm2/", name: "Потешки 2", icon: "/fkpm2/assets/icon.png",
      summary: "Сборник детских стихов и потешек."),
    Project(
      route: "/8ball/", name: "Endless Answers", icon: "/8ball/assets/oracle.png",
      summary: "Шар предсказаний."),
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

  func document(_ name: String, language: String) throws -> HTML {
    let file = folder.appendingPathComponent("\(name).\(language).md")
    let source = try String(contentsOf: file, encoding: .utf8)
    guard !source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      throw SiteError("Empty project document: \(file.lastPathComponent)")
    }
    return try ArticleBody(source, base: base, sectionIDPrefix: language + "-").html
  }
}

extension Project {
  func generate(in output: inout Site, root: URL) throws {
    guard let site else { return }
    try BasePath.validate(route: route)
    let folder = root.appendingPathComponent("Content/Projects")
      .appendingPathComponent(String(route.dropFirst()))
    let context = ProjectContext(project: self, base: output.base, folder: folder)
    try output.copyAssets(from: folder, to: route)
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
