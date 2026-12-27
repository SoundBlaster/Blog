import Foundation
import Testing

@testable import Blog
@testable import SiteCore

@Test("Each publication mode has an independent output and canonical base")
func publicationModes() throws {
  let preview = try Publication(.preview)
  let staging = try Publication(.staging)
  let production = try Publication(.production)
  #expect(preview.url("/") == "http://127.0.0.1:8788/new-blog/")
  #expect(staging.url("/я/") == "https://egormerkushev.ru/new-blog/%D1%8F/")
  #expect(production.url("/я/") == "https://egormerkushev.ru/%D1%8F/")
  #expect(staging.url("/е\u{308}/") == staging.url("/ё/"))
  #expect(Set(PublicationMode.allCases.map(\.outputDirectory)).count == 3)
  #expect(throws: SiteError.self) { try Publication(.production, prefix: "/new-blog/") }
}

@Test("Agent exports rebase links and images, preserving code, external URLs and lists")
func exportedLinks() throws {
  let build = try Publication(.staging)
  let body = try ArticleBody(
    """
    ## Раздел

    [![Изображение](a.png)](/archive/) [вверх](#section-1)
    [External](https://example.org/) [Почта](mailto:hello@example.org)

    1. Один
    2. Два

    ~~~swift
    let example = "[link](/archive/)"
    ~~~
    """, base: build.base)
  let url = try #require(URL(string: build.url("/я/")))
  let result = body.markdown(at: url)
  #expect(result.contains("[![Изображение](\(build.url("/я/a.png")))](\(build.url("/archive/")))"))
  #expect(result.contains(url.absoluteString + "#section-1"))
  #expect(result.contains("https://example.org/"))
  #expect(result.contains("mailto:hello@example.org"))
  #expect(result.contains("2. Два"))
  #expect(result.contains(#"let example = "[link](/archive/)""#))
}

@Test("Article descriptions fall back to bounded prose without the surrounding markup")
func fallbackDescription() throws {
  let text = "Один **два** [три](/archive/)."
  let short = try ArticleBody(text, base: BasePath("/"))
  #expect(short.excerpt == "Один два три.")
  let long = try ArticleBody(String(repeating: text + " ", count: 25), base: BasePath("/"))
  #expect(long.excerpt.count <= 165)
  #expect(long.excerpt.hasSuffix("…"))
}

@Test("HTML, JSON-LD and XML preserve literal titles containing script end tags")
func discoveryEscaping() throws {
  let build = try Publication(.staging)
  let title = #"<X> & "</script>" 'Y'"#
  let body = try ArticleBody("A & B", base: build.base)
  let post = Article(
    title: title, date: "2024-02-29", route: "/sample/", topic: "R&D", summary: title,
    cover: nil, isPage: false, folder: URL(fileURLWithPath: "/"), body: body)
  var site = Site(base: build.base)
  try site.add(Layout(base: build.base, live: false).article(post, next: nil))
  try site.add(
    "/app/privacy.html",
    data: Data(
      """
      <html lang="en"><head><title>Test &amp; privacy</title>
      <link rel="canonical" href="https://egormerkushev.ru/app/privacy.html"></head></html>
      """.utf8))
  try build.addDiscovery(to: &site, items: [post], feature: post)
  func file(_ path: String) throws -> String {
    let bytes = try #require(site.files[build.base(path)])
    return String(decoding: bytes, as: UTF8.self)
  }
  let html = try file("/sample/index.html")
  let script = try #require(
    html.firstMatch(of: #/<script type="application/ld\+json">([^<]+)</script>/#))
  let json = try #require(
    try JSONSerialization.jsonObject(with: Data(script.1.utf8)) as? [String: Any])
  #expect(json["headline"] as? String == title)
  #expect(json["description"] as? String == title)
  let rss = try file("/rss.xml")
  #expect(rss.contains("Thu, 29 Feb 2024 00:00:00 GMT"))
  #expect(rss.contains("R&amp;D"))
  #expect(rss.contains("&lt;/script&gt;"))
  let privacy = try file("/app/privacy.html")
  #expect(privacy.contains("noindex,nofollow"))
  #expect(privacy.contains(build.url("/app/privacy.html")))
  #expect(privacy.components(separatedBy: "rel=\"canonical\"").count == 2)
}
