import Foundation
import SiteCore

/// A frozen index of public links and feed identifiers, separate from new articles.
struct WordPress: Decodable {
  struct Collection: Decodable {
    let path: String
    let title: String
    let posts: [Int]
  }

  let guids: [String: String]
  let collections: [Collection]

  static func load(from root: URL) throws -> WordPress? {
    let file = root.appendingPathComponent("Content/WordPress.json")
    guard FileManager.default.fileExists(atPath: file.path) else { return nil }
    return try JSONDecoder().decode(Self.self, from: Data(contentsOf: file))
  }

  func addCollections(to site: inout Site, layout: Layout, posts: [Article]) throws {
    for group in collections where group.posts.count > 1 {
      let keys = Set(group.posts.map { "wp-\($0)" })
      let entries = posts.filter { keys.contains($0.folder.lastPathComponent) }
      guard !entries.isEmpty else { continue }
      try site.add(Page(group.path) {
        layout.document(
          group.title, active: "/archive/",
          description: "\(group.title). Из архива блога Егора Меркушева."
        ) {
          """
          <div class="wrap listing"><h1>\(group.title) <sup>\(entries.count)</sup></h1>
          """
          for entry in entries { layout.row(entry) }
          """
          <a class="more" href="\(layout.base("/archive/"))">Весь архив \(Layout.arrow)</a></div>
          """
        }
      })
    }
  }
}
