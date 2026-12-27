import Foundation
import Testing

@testable import Blog
@testable import SiteCore

private let projectRoot = URL(fileURLWithPath: #filePath)
  .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

@Test(
  "BuildHunter keeps its routes, languages, icon and discovery metadata",
  arguments: PublicationMode.allCases)
func buildHunterPages(_ mode: PublicationMode) throws {
  let build = try Publication(mode)
  let site = try Blog(root: projectRoot, publication: build).makeSite()
  let base = build.base
  func file(_ path: String) throws -> String {
    String(decoding: try #require(site.files[base(path)]), as: UTF8.self)
  }

  let icon = try #require(site.files[base("/assets/buildhunter.png")])
  #expect(site.files[base("/buildhunter/assets/icon.png")] == icon)
  #expect(site.files[base("/buildhunter/licenses/7of10-MIT.txt")] != nil)
  #expect(!site.files.keys.contains { $0.hasPrefix(base("/buildhunter/")) && $0.hasSuffix(".md") })
  for suffix in ["", "support/", "privacy/"] {
    let route = "/buildhunter/" + suffix
    let html = try file(route + "index.html")
    #expect(html.contains("<link rel=\"canonical\" href=\"\(build.url(route))\">"))
    #expect(html.contains("noindex,nofollow") == (mode != .production))
    #expect(html.contains("<link rel=\"icon\" href=\"\(base("/assets/buildhunter.png"))\">"))
    #expect(html.contains("data-language-link href=\"\(base("/buildhunter/support/"))\""))
    #expect(html.contains("data-language-link href=\"\(base("/buildhunter/privacy/"))\""))
    #expect(html.contains("src=\"\(base("/buildhunter/lang.js"))\""))
    #expect(html.contains("<h1 data-lang=\"en\">"))
    #expect(html.contains("<h1 data-lang=\"ru\" hidden>"))
    let type = suffix.isEmpty ? "SoftwareApplication" : "WebPage"
    #expect(html.contains("\"@type\":\"\(type)\""))
    if mode == .production { #expect(try file("/sitemap.xml").contains(build.url(route))) }
  }
  let privacy = try file("/buildhunter/privacy/index.html")
  #expect(privacy.contains("id=\"en-section-1\""))
  #expect(privacy.contains("id=\"ru-section-1\""))
  #expect(!privacy.contains("id=\"section-1\""))
  #expect(
    try file("/buildhunter/support/index.html").contains(
      "https://github.com/SoundBlaster/BuildHunter/issues"))
  #expect(try file("/search.json").contains(base("/buildhunter/")))
  if mode != .preview { #expect(try file("/llms.txt").contains(build.url("/buildhunter/"))) }
}

@Test("A generated project must own a homepage and stay within its route")
func projectBoundaries() throws {
  struct Example: ProjectSite {
    let routes: [String]
    func pages(in context: ProjectContext) -> [Page] {
      routes.map { route in Page(route) { "Test" } }
    }
  }
  let base = try BasePath("/test/")
  for routes in [
    ["/buildhunter/support/"], ["/buildhunter/", "/outside/"], ["/buildhunter/", "/buildhunter/"],
  ] {
    let project = Project(
      route: "/buildhunter/", name: "Demo", icon: "/test.png", summary: "",
      site: Example(routes: routes))
    var site = Site(base: base)
    #expect(throws: SiteError.self) { try project.generate(in: &site, root: projectRoot) }
  }
}

@Test("A missing or duplicate asset alias is an error")
func assetAliases() throws {
  var site = Site(base: try BasePath("/nested/test/"))
  #expect(throws: SiteError.self) { try site.addAlias("/old.png", for: "/current.png") }
  try site.add("/current.png", data: Data([1, 2, 3]))
  try site.addAlias("/old.png", for: "/current.png")
  #expect(site.files["/nested/test/old.png"] == Data([1, 2, 3]))
  #expect(throws: SiteError.self) { try site.addAlias("/old.png", for: "/current.png") }
}
