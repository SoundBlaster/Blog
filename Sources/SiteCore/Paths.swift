import Foundation

public struct SiteError: Error, CustomStringConvertible {
  public let description: String
  public init(_ message: String) { description = message }
}

public struct BasePath: Sendable {
  public let prefix: String

  public init(_ value: String) throws {
    let path = value.hasSuffix("/") ? value : value + "/"
    try Self.validate(route: path)
    prefix = String(path.dropLast())
  }

  /// Routes are decoded paths. Only the URL layer may percent-encode them.
  public static func validate(route: String) throws {
    guard route.first == "/", route.last == "/", !route.contains("//"),
      route.split(separator: "/").allSatisfy({ segment in
        segment.utf8.count <= 255 && !segment.hasPrefix(".")
          && segment.allSatisfy { $0.isLetter || $0.isNumber || "-_.".contains($0) }
      })
    else { throw SiteError("Некорректный путь: \(route)") }
  }

  public func callAsFunction(_ path: String) -> String { prefix + path }

  public func link(_ value: String) throws -> String {
    let path = value.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !path.isEmpty, !path.hasPrefix("//"), !path.contains("\\"),
      !path.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains)
    else { throw SiteError("Некорректная ссылка: \(value)") }
    if let scheme = URLComponents(string: path)?.scheme?.lowercased(),
      !["https", "http", "mailto", "tel"].contains(scheme)
    {
      throw SiteError("Недопустимая схема: \(scheme)")
    }
    return path.hasPrefix("/") ? self(path) : path
  }
}
