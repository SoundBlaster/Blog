import Foundation
import SiteCore

enum PublicationMode: String, CaseIterable {
  case preview, staging, production

  var outputDirectory: String {
    switch self {
    case .preview: "preview"
    case .staging: "release"
    case .production: "production"
    }
  }
}

/// A mode owns both its URL space and its output tree. Only staging is uploaded.
struct Publication {
  static let domain = "https://egormerkushev.ru"
  static let author = "Егор Меркушев"
  let mode: PublicationMode
  let base: BasePath
  let origin: String

  init(_ mode: PublicationMode, prefix: String? = nil) throws {
    self.mode = mode
    base = try BasePath(prefix ?? (mode == .production ? "/" : "/new-blog"))
    guard mode != .production || base.prefix.isEmpty else {
      throw SiteError("Production requires the domain root.")
    }
    origin = mode == .preview ? "http://127.0.0.1:8788" : Self.domain
  }

  func url(_ route: String) -> String {
    var parts = URLComponents()
    parts.path = base(route).precomposedStringWithCanonicalMapping
    return origin + parts.percentEncodedPath
  }

  func image(for article: Article?) -> String {
    if let article, let file = article.cover, !file.lowercased().hasSuffix(".svg") {
      return url(article.route + file)
    }
    return url("/assets/social.png")
  }
}
