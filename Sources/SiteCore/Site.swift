import Foundation

public struct Page {
  public let route: String
  public let html: HTML

  public init(_ route: String, @HTMLBuilder render: () -> HTML) {
    self.route = route
    html = render()
  }
}

/// One build owns a directory tree in memory. Only explicitly added files are served.
public struct Site {
  public let base: BasePath
  private(set) var files = [String: Data]()
  private var keys = Set<String>()
  public var count: Int { files.count }

  public init(base: BasePath) { self.base = base }

  public mutating func add(_ page: Page) throws {
    try BasePath.validate(route: page.route)
    try add(page.route + "index.html", data: Data(page.html.value.utf8))
  }

  /// Serve a legacy address from an existing asset, without a second source file.
  public mutating func addAlias(_ alias: String, for path: String) throws {
    guard let data = files[base(path)] else {
      throw SiteError("Missing alias target: \(path)")
    }
    try add(alias, data: data)
  }

  public mutating func add(_ path: String, data: Data) throws {
    let key = base(path)
    guard path.hasPrefix("/"), !path.hasSuffix("/"), !path.contains("//"),
      !path.contains("\\"), !path.contains("%"),
      !path.split(separator: "/").contains(where: { $0.hasPrefix(".") }),
      keys.insert(key.lowercased()).inserted
    else { throw SiteError("Конфликт или некорректное имя файла: \(key)") }
    files[key] = data
  }

  /// Process custom pages and copied HTML uniformly, including standalone .html routes.
  public mutating func decoratePages(_ transform: (String, String) throws -> String) rethrows
    -> [String]
  {
    var routes: [String] = []
    for key in files.keys.filter({ $0.hasSuffix(".html") }).sorted() {
      var route = String(key.dropFirst(base.prefix.count))
      if route.hasSuffix("/index.html") { route.removeLast("index.html".count) }
      let html = String(decoding: files[key]!, as: UTF8.self)
      files[key] = Data(try transform(route, html).utf8)
      routes.append(route)
    }
    return routes
  }

  /// Markdown and configuration are never copied, including from article folders.
  public mutating func copyAssets(from folder: URL, to route: String = "/") throws {
    try BasePath.validate(route: route)
    let allowed = [
      "html", "css", "js", "mjs", "jpg", "jpeg", "png", "svg", "webp", "avif", "gif", "ico",
      "woff2", "mp4", "webm", "pdf", "json", "txt",
    ]
    let props: Set<URLResourceKey> = [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey]
    for file in try FileManager.default.contentsOfDirectory(
      at: folder, includingPropertiesForKeys: Array(props), options: [.skipsHiddenFiles])
    {
      let values = try file.resourceValues(forKeys: props)
      if values.isSymbolicLink == true { throw SiteError("Символическая ссылка: \(file.path)") }
      let path = route + file.lastPathComponent
      if values.isDirectory == true {
        try copyAssets(from: file, to: path + "/")
      } else if values.isRegularFile == true && allowed.contains(file.pathExtension.lowercased()) {
        try add(path, data: Data(contentsOf: file))
      }
    }
  }

  public func validate() throws {
    var errors: [String] = []
    let attribute = #/(?i)\s(?:src|href|poster)\s*=\s*["']([^"']*)["']/#
    let cssURL = #/(?i)url\(\s*["']?([^"')\s]+)["']?\s*\)/#
    for (path, bytes) in files where path.hasSuffix(".html") || path.hasSuffix(".css") {
      let text = String(decoding: bytes, as: UTF8.self)
      let baseURL = URL(string: "https://local.invalid")!.appendingPathComponent(
        String(path.dropFirst()))
      for match in text.matches(of: path.hasSuffix(".css") ? cssURL : attribute) {
        let target = String(match.1).replacingOccurrences(of: "&amp;", with: "&")
        if target.hasPrefix("data:") { continue }
        guard !target.isEmpty, let url = URL(string: target, relativeTo: baseURL)?.absoluteURL
        else {
          errors.append("\(path) → \(target)")
          continue
        }
        if url.host != "local.invalid" { continue }
        let file =
          url.path
          + (url.hasDirectoryPath ? (url.path.hasSuffix("/") ? "" : "/") + "index.html" : "")
        guard let destination = files[file] else {
          errors.append("\(path) → \(target)")
          continue
        }
        if file.hasSuffix(".html"), let fragment = url.fragment(percentEncoded: false),
          !fragment.isEmpty
        {
          let document = String(decoding: destination, as: UTF8.self)
          if !document.contains("id=\"\(fragment)\"") && !document.contains("id='\(fragment)'") {
            errors.append("\(path) → \(target)")
          }
        }
      }
    }
    if !errors.isEmpty {
      throw SiteError("Неработающие ссылки:\n" + errors.sorted().joined(separator: "\n"))
    }
  }

  /// The parent stays mounted in Docker. Stage and validate before replacing the served tree.
  public func publish(in folder: URL) throws {
    try validate()
    let fm = FileManager.default
    try fm.createDirectory(at: folder, withIntermediateDirectories: true)
    let live = folder.appendingPathComponent("public")
    let marker = folder.appendingPathComponent(".blog-output")
    let stage = folder.appendingPathComponent(UUID().uuidString)
    defer { try? fm.removeItem(at: stage) }
    for (path, bytes) in files {
      let file = stage.appendingPathComponent(String(path.dropFirst()))
      try fm.createDirectory(
        at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
      try bytes.write(to: file)
    }
    if fm.fileExists(atPath: live.path) {
      guard fm.fileExists(atPath: marker.path) else {
        throw SiteError("Неизвестная папка \(live.path)")
      }
      _ = try fm.replaceItemAt(live, withItemAt: stage)
    } else {
      try fm.moveItem(at: stage, to: live)
      try Data().write(to: marker)
    }
  }
}
