import Foundation
import SiteCore

extension Publication {
  func addDiscovery(
    to site: inout Site, items: [Article], feature: Article, projects: [Project] = Project.all,
    feedIDs: [String: String] = [:]
  ) throws {
    // makeSite has already rejected duplicate file paths.
    let articles = Dictionary(uniqueKeysWithValues: items.map { ($0.route, $0) })
    let routes = try site.decoratePages { route, html in
      let project = projects.first { route.hasPrefix($0.route) }
      return try annotate(
        html, route: route, article: articles[route], feature: feature, project: project)
    }
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    var records: [[String: String]] = []
    for item in items {
      let path = item.route
      guard let address = URL(string: url(path)) else { throw SiteError("Invalid URL: \(path)") }
      var record = [
        "title": item.title, "summary": item.summary, "date": item.date,
        "author": Self.author, "language": item.language, "topic": item.topic,
        "kind": item.isPage ? "page" : "article", "url": address.absoluteString,
        "markdownURL": url(path + "article.md"), "jsonURL": url(path + "article.json"),
      ]
      if let file = item.cover { record["cover"] = url(path + file) }
      records.append(record)
      let markdown = """
        # \(item.title)

        \(Self.author) · \(item.date) · \(item.topic)

        <\(address.absoluteString)>

        \(item.body.markdown(at: address).trimmingCharacters(in: .whitespacesAndNewlines))

        """
      try site.add(path + "article.md", data: Data(markdown.utf8))
      record["markdown"] = markdown
      try site.add(path + "article.json", data: encoder.encode(record))
    }
    try site.add("/articles.json", data: encoder.encode(records))
    let feed = try rss(items.filter { !$0.isPage }, feedIDs: feedIDs)
    try site.add("/rss.xml", data: Data(feed.utf8))
    if mode != .preview {
      try site.add("/llms.txt", data: Data(agentIndex(items, projects: projects).utf8))
    }
    if mode == .production {
      try site.add("/sitemap.xml", data: Data(sitemap(routes).utf8))
      let robots = "User-agent: *\nAllow: /\n\nSitemap: \(url("/sitemap.xml"))\n"
      try site.add("/robots.txt", data: Data(robots.utf8))
    }
  }

  private func sitemap(_ routes: [String]) -> String {
    HTML {
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
      """
      for route in routes {
        "\n  <url><loc>\(url(route))</loc></url>"
      }
      "\n</urlset>\n"
    }.value
  }

  private func rss(_ posts: [Article], feedIDs: [String: String]) throws -> String {
    let calendar = Date.ISO8601FormatStyle().year().month().day()
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(secondsFromGMT: 0)
    formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss 'GMT'"
    let dates = try posts.map { formatter.string(from: try calendar.parse($0.date)) }
    return HTML {
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom">
      <channel>
        <title>\(Self.author)</title>
        <link>\(url("/"))</link>
        <description>Разработка, технологии и проекты Егора Меркушева</description>
        <language>ru</language>
        <atom:link href="\(url("/rss.xml"))" rel="self" type="application/rss+xml"/>
      """
      for (item, date) in zip(posts, dates) {
        let guid = feedIDs[item.folder.lastPathComponent]
        """

          <item>
            <title>\(item.title)</title>
            <description>\(item.summary)</description>
            <category>\(item.topic)</category>
            <link>\(url(item.route))</link>
            <guid isPermaLink="\(guid == nil ? "true" : "false")">\(guid ?? url(item.route))</guid>
            <pubDate>\(date)</pubDate>
          </item>
        """
      }
      "\n</channel>\n</rss>\n"
    }.value
  }

  private func agentIndex(_ items: [Article], projects: [Project]) -> String {
    func entry(_ title: String, _ href: String, _ summary: String) -> String {
      let label = title.replacingOccurrences(of: "[", with: "\\[").replacingOccurrences(
        of: "]", with: "\\]")
      return "- [\(label)](\(href)): \(summary)"
    }
    var lines = [
      "# \(Self.author)", "",
      "> Авторский блог о разработке под платформы Apple, программной инженерии и проектах автора.",
      "", "## Навигация", "",
      entry("Архив", url("/archive/"), "Статьи по годам."),
      entry("JSON", url("/articles.json"), "Метаданные и ссылки на HTML, Markdown и JSON."),
      entry("RSS", url("/rss.xml"), "Лента публикаций."),
      "", "## Статьи", "",
    ]
    for post in items where !post.isPage {
      lines.append(entry(post.title, url(post.route + "article.md"), post.summary))
    }
    lines += ["", "## Проекты", ""]
    for project in projects {
      let link = project.route.hasPrefix("https://") ? project.route : url(project.route)
      lines.append(entry(project.name, link, project.summary))
    }
    for page in items where page.isPage {
      lines.append(entry(page.title, url(page.route + "article.md"), page.summary))
    }
    return lines.joined(separator: "\n") + "\n"
  }
}
