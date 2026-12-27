import Foundation
import SiteCore
import Testing

@testable import Blog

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
  let normal = try Blog(root: folder, preview: false, base: base).makeSite()
  let preview = try Blog(root: folder, preview: true, base: base).makeSite()
  #expect(preview.count == normal.count + 2)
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
