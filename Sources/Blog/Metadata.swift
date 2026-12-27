import Foundation
import SiteCore

extension Publication {
  /// Apply the same indexing policy to hand-written landing pages and Swift pages.
  /// Existing rich previews of standalone apps are kept, with their URLs rebased.
  func annotate(
    _ source: String, route: String, article: Article?, feature: Article, project: Project?
  ) throws
    -> String
  {
    guard let end = source.range(of: "</head>", options: .caseInsensitive) else {
      throw SiteError("Missing </head> at \(route)")
    }
    var head = String(source[..<end.lowerBound])
    let canonical = url(route)
    let isBlog = head.contains("data-base=")
    if !isBlog {
      head = head.replacingOccurrences(of: Self.domain + "/", with: url("/"))
    }

    guard let titleMatch = head.firstMatch(of: #/(?i)<title>([^<]+)</title>/#) else {
      throw SiteError("Missing title at \(route)")
    }
    let title = Self.decoded(String(titleMatch.1))
    let descriptionMatch = head.firstMatch(
      of: #/(?i)<meta\s+name="description"\s+content="([^"]*)"/#)
    let description =
      article?.summary ?? descriptionMatch.map { Self.decoded(String($0.1)) } ?? title
    let language = head.firstMatch(of: #/<html\s+lang="([^"]+)"/#).map { String($0.1) } ?? "ru"
    let image = project.map { url($0.icon) } ?? image(for: route == "/" ? feature : article)
    let imageAlt =
      project?.name ?? (route == "/" ? feature.title : article?.cover == nil ? Self.author : title)
    let isPost = article.map { !$0.isPage } ?? false

    let schema: HTML
    if head.contains("application/ld+json") {
      schema = ""
    } else {
      let type: String
      switch route {
      case "/": type = "WebSite"
      case "/archive/", "/projects/": type = "CollectionPage"
      case _ where ["/category/", "/tag/", "/type/"].contains(where: route.hasPrefix):
        type = "CollectionPage"
      default: type = isPost ? "BlogPosting" : "WebPage"
      }
      var data: [String: Any] = [
        "@context": "https://schema.org", "@type": type, "url": canonical,
        "name": article?.title ?? title, "description": description, "inLanguage": language,
        "image": image,
        "author": [
          "@type": "Person", "name": Self.author, "url": url("/"),
          "sameAs": ["https://github.com/SoundBlaster"],
        ] as [String: Any],
      ]
      if let project, project.route == route, let app = project.application {
        data["@type"] = "SoftwareApplication"
        data["name"] = project.name
        data["operatingSystem"] = app.platform
        data["applicationCategory"] = app.category
      }
      if let article {
        data["datePublished"] = article.date
        if isPost {
          data["headline"] = article.title
          data["mainEntityOfPage"] = canonical
          data["articleSection"] = article.topic
          data["keywords"] = [article.topic]
        }
      }
      schema = try Self.jsonLD(data)
    }
    let tags = HTML {
      if mode != .production {
        #"<meta name="robots" content="noindex,nofollow">"#
      }
      if !head.contains("rel=\"canonical\"") {
        "<link rel=\"canonical\" href=\"\(canonical)\">"
      }
      if descriptionMatch == nil {
        "<meta name=\"description\" content=\"\(description)\">"
      }
      if !head.contains("property=\"og:title\"") {
        """
        <meta property="og:type" content="\(isPost ? "article" : "website")">
        <meta property="og:site_name" content="\(Self.author)">
        <meta property="og:url" content="\(canonical)">
        <meta property="og:title" content="\(article?.title ?? title)">
        <meta property="og:description" content="\(description)">
        <meta property="og:image" content="\(image)">
        <meta property="og:image:alt" content="\(imageAlt)">
        <meta property="og:locale" content="\(language == "en" ? "en_US" : "ru_RU")">
        """
      }
      if let article {
        """
        <meta name="author" content="\(Self.author)">
        <link rel="alternate" type="text/markdown" href="\(url(route + "article.md"))">
        <link rel="alternate" type="application/json" href="\(url(route + "article.json"))">
        """
        if isPost {
          """
          <meta property="article:published_time" content="\(article.date)">
          <meta property="article:section" content="\(article.topic)">
          """
        }
      }
      if isBlog {
        "<link rel=\"alternate\" type=\"application/rss+xml\" title=\"\(Self.author)\" href=\"\(url("/rss.xml"))\">"
        if route == "/" {
          "<link rel=\"alternate\" type=\"application/json\" href=\"\(url("/articles.json"))\">"
        }
      }
      schema
    }
    return head + "\n" + tags.value + "\n" + source[end.lowerBound...]
  }

  private static func decoded(_ text: String) -> String {
    text.replacingOccurrences(of: "&quot;", with: "\"")
      .replacingOccurrences(of: "&#39;", with: "'")
      .replacingOccurrences(of: "&lt;", with: "<")
      .replacingOccurrences(of: "&gt;", with: ">")
      .replacingOccurrences(of: "&amp;", with: "&")
  }

  /// A JSON string can contain literal HTML end tags. Keep them out of script data.
  static func jsonLD(_ object: [String: Any]) throws -> HTML {
    let bytes = try JSONSerialization.data(
      withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes])
    let json = String(decoding: bytes, as: UTF8.self).replacingOccurrences(of: "<", with: "\\u003c")
    return "<script type=\"application/ld+json\">\(HTML(raw: json))</script>"
  }
}
