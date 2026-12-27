import Foundation
import Testing

@testable import Blog
@testable import SiteCore

@Test("Drafts, their resources and private fields are excluded together")
func visibility() throws {
  let root = try #require(ProcessInfo.processInfo.environment["BLOG_BUILD_ROOT"])
  let folder = URL(fileURLWithPath: root).appendingPathComponent(UUID().uuidString)
  defer { try? FileManager.default.removeItem(at: folder) }
  let fm = FileManager.default
  let publicFolder = folder.appendingPathComponent("Public")
  try fm.createDirectory(at: publicFolder, withIntermediateDirectories: true)
  let content = folder.appendingPathComponent("Content/Articles")
  for key in ["public", "secret"] {
    let page = content.appendingPathComponent(key)
    try fm.createDirectory(at: page, withIntermediateDirectories: true)
    let md = """
      ---
      title: \(key)
      date: 2026-01-01
      path: /\(key)/
      draft: \(key == "secret")
      ---
      Содержимое
      """
    try Data(md.utf8).write(to: page.appendingPathComponent("article.md"))
    try Data().write(to: page.appendingPathComponent("photo.png"))
  }
  let base = try BasePath("/new-blog/")
  for mode in PublicationMode.allCases {
    let build = try Publication(mode)
    let site = try Blog(root: folder, publication: build, projects: []).makeSite()
    let files = site.files
    for name in ["index.html", "photo.png", "article.md", "article.json"] {
      #expect(files[build.base("/public/" + name)] != nil)
      #expect((files[build.base("/secret/" + name)] != nil) == (mode == .preview))
    }
    for name in ["rss.xml", "articles.json", "search.json", "archive/index.html"] {
      let data = try #require(files[build.base("/" + name)])
      #expect(String(decoding: data, as: UTF8.self).contains("secret") == (mode == .preview))
    }
    #expect((files[build.base("/llms.txt")] != nil) == (mode != .preview))
    #expect((files["/robots.txt"] != nil) == (mode == .production))
    #expect((files["/sitemap.xml"] != nil) == (mode == .production))
    if mode != .preview {
      for data in files.values {
        let content = String(decoding: data, as: UTF8.self)
        #expect(!content.contains("secret"))
        #expect(!content.contains("draft:"))
      }
    }
  }
  let file = content.appendingPathComponent("secret/article.md")
  try Data("---\ntitle: Oops\ndraft: tru\n---\nText".utf8).write(to: file)
  #expect(throws: SiteError.self) {
    try Article.load(file.deletingLastPathComponent(), base: base, preview: false)
  }
}

@Test("Calendar dates must survive a round trip, including leap days")
func calendarDate() throws {
  let root = try #require(ProcessInfo.processInfo.environment["BLOG_BUILD_ROOT"])
  let folder = URL(fileURLWithPath: root).appendingPathComponent(UUID().uuidString)
  try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
  defer { try? FileManager.default.removeItem(at: folder) }
  let file = folder.appendingPathComponent("article.md")
  let base = try BasePath("/")
  func load(_ date: String) throws -> Article? {
    let md = "---\ntitle: Дата\ndate: \(date)\npath: /date/\n---\nТекст"
    try Data(md.utf8).write(to: file)
    return try Article.load(folder, base: base, preview: true)
  }
  #expect(try load("2024-02-29")?.dateLabel == "29 февраля 2024")
  #expect(throws: SiteError.self) { try load("2025-02-29") }
  #expect(throws: SiteError.self) { try load("2024-13-01") }
}
