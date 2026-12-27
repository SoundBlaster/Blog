import Foundation
import SiteCore
import Testing

@Test("Only explicit HTML is interpolated as markup")
func escaping() {
  let name = "a<b&\"'>"
  let snippet: HTML = "<b>\(name)</b>"
  let page = HTML {
    "<div>"
    for _ in 0..<2 { "\(snippet)" }
    "</div>"
  }
  #expect(
    page.value == "<div><b>a&lt;b&amp;&quot;&#39;&gt;</b><b>a&lt;b&amp;&quot;&#39;&gt;</b></div>")
}

@Test(
  "Routes are decoded absolute paths",
  arguments: ["wrong", "/../", "/.env/", "/a//b/", "/%2e%2e/", "/x?d/", "/x#y/", "/a\\b/"])
func invalidPath(_ path: String) {
  #expect(throws: SiteError.self) { try BasePath.validate(route: path) }
}

@Test(
  "Relative, internal and off-site destinations remain distinct",
  arguments: ["/", "/new-blog", "/a/b/"])
func links(_ prefix: String) throws {
  let base = try BasePath(prefix)
  let body = try ArticleBody(
    """
    ## Раздел
    [Архив](/archive/) [Ссылка](https://example.org/) ![Фото](local.jpg)

    <script>bad()</script>

    1. Тест

    ~~~swift
    let x: Array<String> = []
    ~~~
    """, base: base)
  #expect(body.sections.first?.title == "Раздел")
  #expect(body.html.value.contains("href=\"\(base("/archive/"))\""))
  #expect(body.html.value.contains("href=\"https://example.org/\""))
  #expect(body.html.value.contains("src=\"local.jpg\""))
  #expect(!body.html.value.contains("<script>"))
  #expect(body.html.value.contains("Array&lt;String&gt;"))
  #expect(throws: SiteError.self) { try base.link("javascript:alert(1)") }
}

@Test("Page routes must be unique even on a case insensitive volume")
func collisions() throws {
  var site = Site(base: try BasePath("/new-blog"))
  try site.add(Page("/Post/") { "один" })
  #expect(throws: SiteError.self) { try site.add(Page("/post/") { "два" }) }
  #expect(throws: SiteError.self) { try site.add("/Post/index.html", data: Data()) }
}

@Test("Relative media, CSS and percent-encoded links resolve under the mount")
func resources() throws {
  var site = Site(base: try BasePath("/new-blog"))
  try site.add(Page("/") { #"<a href="/new-blog/%D1%8F/?a=1#h">Текст</a>"# })
  try site.add(Page("/я/") { #"<h2 id="h">Я</h2><link href="../blog.css"><img src="a.png">"# })
  try site.add("/blog.css", data: Data("a{background:url('я/a.png')}".utf8))
  #expect(throws: SiteError.self) { try site.validate() }
  try site.add("/я/a.png", data: Data())
  try site.validate()
  try site.add(Page("/bad/") { #"<a href="/я/">Мимо префикса</a>"# })
  #expect(throws: SiteError.self) { try site.validate() }
}

@Test("A failed rebuild never erases the working preview")
func publish() throws {
  let env = ProcessInfo.processInfo.environment
  let root = try #require(env["BLOG_BUILD_ROOT"])
  let folder = URL(fileURLWithPath: root).appendingPathComponent(UUID().uuidString)
  defer { try? FileManager.default.removeItem(at: folder) }
  var site = Site(base: try BasePath("/"))
  try site.add(Page("/") { "OK" })
  try site.publish(in: folder)
  try site.add(Page("/missing/") { #"<img src="./lost.png">"# })
  #expect(throws: SiteError.self) { try site.publish(in: folder) }
  let content = try String(
    contentsOf: folder.appendingPathComponent("public/index.html"), encoding: .utf8)
  #expect(content == "OK")
}

@Test("Fragments must resolve in the linked document")
func fragment() throws {
  var site = Site(base: try BasePath("/"))
  try site.add(Page("/") { #"<a href="/about/#missing">Об авторе</a>"# })
  try site.add(Page("/about/") { #"<h2 id="available">Об авторе</h2>"# })
  #expect(throws: SiteError.self) { try site.validate() }
}
