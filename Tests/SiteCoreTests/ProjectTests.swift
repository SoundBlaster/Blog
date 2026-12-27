import Foundation
import Testing

@testable import Blog
@testable import SiteCore

private let projectRoot = URL(fileURLWithPath: #filePath)
  .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

@Test(
  "Generated project sites preserve public routes, languages and discovery metadata",
  arguments: PublicationMode.allCases)
func projectPages(_ mode: PublicationMode) throws {
  let build = try Publication(mode)
  let site = try Blog(root: projectRoot, publication: build).makeSite()
  let base = build.base
  func file(_ path: String) throws -> String {
    String(decoding: try #require(site.files[base(path)]), as: UTF8.self)
  }

  let search = try file("/search.json")
  let index = mode == .preview ? "" : try file("/llms.txt")
  let sitemap = mode == .production ? try file("/sitemap.xml") : ""
  let projects = Project.all.filter { $0.route.hasPrefix("/") }
  let existing = ["buildhunter", "dreams", "7of10", "markermap", "8ball", "voxelrace", "fkpm2"]
  for slug in existing {
    let prefix = "/\(slug)/"
    let project = try #require(projects.first { $0.route == prefix })
    #expect(project.site != nil)
    #expect(site.files[base(project.icon)] != nil)
    #expect(search.contains(base(prefix)))
    if mode != .preview { #expect(index.contains(build.url(prefix))) }
    #expect(!site.files.keys.contains { $0.hasPrefix(base(prefix)) && $0.hasSuffix(".md") })
    let paths = slug == "fkpm2" ? ["", "privacy.html"] : ["", "support/", "privacy/"]
    for path in paths {
      let route = prefix + path
      let html = try file(route.hasSuffix("/") ? route + "index.html" : route)
      #expect(html.contains("<link rel=\"canonical\" href=\"\(build.url(route))\">"))
      #expect(html.contains("noindex,nofollow") == (mode != .production))
      #expect(html.contains("=\"ru\"") && html.contains("=\"en\""), "\(route)")
      let scripts = html.matches(of: #/<script type="application/ld\+json">([^<]+)</script>/#)
      #expect(scripts.count == 1)
      let script = try #require(scripts.first)
      let schema = try #require(
        try JSONSerialization.jsonObject(with: Data(script.1.utf8)) as? [String: Any])
      #expect(schema["url"] as? String == build.url(route))
      #expect(schema["@type"] as? String == (path.isEmpty ? "SoftwareApplication" : "WebPage"))
      if path.isEmpty {
        #expect(schema["name"] as? String == project.name)
        #expect(schema["operatingSystem"] as? String == project.application?.platform)
        #expect(schema["applicationCategory"] as? String == project.application?.category)
      }
      if mode == .production { #expect(sitemap.contains("<loc>\(build.url(route))</loc>")) }
    }
  }
  #expect(site.files[base("/fkpm2/privacy.html/index.html")] == nil)
  #expect(try file("/fkpm2/privacy.html").contains("id=\"english\""))
  #expect(try file("/fkpm2/privacy.html").contains("id=\"russian\""))
  #expect(try file("/7of10/index.html").contains(build.url("/7of10/") + "?lang=en"))
  #expect(try file("/7of10/index.html").contains("id=\"comparison-range\""))
  #expect(try file("/markermap/index.html").contains("<dialog "))
  #expect(try file("/markermap/support/index.html").contains("<details>"))
  #expect(try file("/dreams/index.html").contains("assets/rain.mp4"))
  #expect(site.files[base("/7of10/assets/fonts/LICENSE-Gatchina.txt")] != nil)
  #expect(site.files[base("/markermap/fonts/OFL.txt")] != nil)
  #expect(search.contains("https://github.com/0al-spec/SpecGraph"))
  #expect(site.files[base("/specgraph/index.html")] == nil)

  let icon = try #require(site.files[base("/assets/buildhunter.png")])
  #expect(site.files[base("/buildhunter/assets/icon.png")] == icon)
  #expect(site.files[base("/buildhunter/licenses/7of10-MIT.txt")] != nil)
  for suffix in ["", "support/", "privacy/"] {
    let route = "/buildhunter/" + suffix
    let html = try file(route + "index.html")
    #expect(html.contains("<link rel=\"icon\" href=\"\(base("/assets/buildhunter.png"))\">"))
    #expect(html.contains("data-language-link href=\"\(base("/buildhunter/support/"))\""))
    #expect(html.contains("data-language-link href=\"\(base("/buildhunter/privacy/"))\""))
    #expect(html.contains("src=\"\(base("/buildhunter/lang.js"))\""))
    #expect(html.contains("<h1 data-lang=\"en\">"))
    #expect(html.contains("<h1 data-lang=\"ru\" hidden>"))
  }
  let privacy = try file("/buildhunter/privacy/index.html")
  #expect(privacy.contains("id=\"en-section-1\""))
  #expect(privacy.contains("id=\"ru-section-1\""))
  #expect(!privacy.contains("id=\"section-1\""))
  #expect(
    try file("/buildhunter/support/index.html").contains(
      "https://github.com/SoundBlaster/BuildHunter/issues"))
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

@Test("A named HTML page resolves both navigation and fragment links at a nested mount")
func projectFileRoute() throws {
  var site = Site(base: try BasePath("/nested/preview"))
  try site.add(Page("/book/") { #"<a href="privacy.html#english">Privacy</a>"# })
  try site.add(Page("/book/privacy.html") { #"<a href="./" id="english">Back</a>"# })
  try site.validate()
  #expect(site.files["/nested/preview/book/privacy.html"] != nil)
  for invalid in [
    "/book/privacy.html", "/book/index.html", "/book/../other.html", "/.secret.html",
    "/book/privacy.php", "/book//broken.html", "/book/bad?name.html",
  ] {
    #expect(throws: SiteError.self) { try site.add(Page(invalid) { "Invalid" }) }
  }
}

@Test("Project Markdown preserves punctuation, compact lists and escaped content")
func productMarkdown() throws {
  let source = "Apple's terms\n\n- **First:** [Support](/demo/support/)\n- <script>unsafe</script>"
  let base = try BasePath("/prefix")
  let project = try ArticleBody(source, base: base, style: .project)
  #expect(project.html.value.contains("Apple&#39;s terms"))
  #expect(
    project.html.value.contains(
      #"<li><strong>First:</strong> <a href="/prefix/demo/support/">Support</a></li>"#))
  #expect(!project.html.value.contains("<script>"))
  let article = try ArticleBody(source, base: base)
  #expect(article.html.value.contains("<li><p>"))
}

@Test("FAQ content must form complete heading and answer pairs")
func projectFAQ() throws {
  let base = try BasePath("/preview")
  let questions = try ArticleBody.questions(
    "## Why?\n\n[More](/demo/)\n\n## Where?\n\nHere.", base: base)
  #expect(questions.map(\.title) == ["Why?", "Where?"])
  #expect(questions.first?.answer.value == #"<a href="/preview/demo/">More</a>"#)
  for invalid in [
    "", "## Question", "## Question\n\n## Another", "Text\n\nText",
    "## Question\n\n[bad](javascript:bad)",
  ] {
    #expect(throws: SiteError.self) { try ArticleBody.questions(invalid, base: base) }
  }
}

@Test("Project assets cannot bypass Swift rendering or publish Markdown sources")
func projectSources() throws {
  let root = try #require(ProcessInfo.processInfo.environment["BLOG_BUILD_ROOT"])
  let folder = URL(fileURLWithPath: root).appendingPathComponent(UUID().uuidString)
  let nested = folder.appendingPathComponent("demo")
  let fm = FileManager.default
  try fm.createDirectory(at: nested, withIntermediateDirectories: true)
  defer { try? fm.removeItem(at: folder) }
  let base = try BasePath("/")
  var site = Site(base: base)
  try Data("Original".utf8).write(to: nested.appendingPathComponent("support.en.md"))
  try site.copyAssets(from: folder, allowHTML: false)
  #expect(site.files.isEmpty)
  try Data("Old page".utf8).write(to: nested.appendingPathComponent("privacy.html"))
  #expect(throws: SiteError.self) { try site.copyAssets(from: folder, allowHTML: false) }
}
