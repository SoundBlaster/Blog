import Foundation

/// Literals are markup. Interpolated strings are text, including inside quoted attributes.
public struct HTML: ExpressibleByStringInterpolation, Sendable {
  public let value: String

  public init(raw: String) { value = raw }
  public init(stringLiteral value: String) { self.value = value }
  public init(stringInterpolation: StringInterpolation) { value = stringInterpolation.output }
  public init(@HTMLBuilder content: () -> HTML) { self = content() }

  public struct StringInterpolation: StringInterpolationProtocol {
    fileprivate var output = ""
    public init(literalCapacity: Int, interpolationCount: Int) {
      output.reserveCapacity(literalCapacity)
    }
    public mutating func appendLiteral(_ s: String) { output += s }
    public mutating func appendInterpolation(_ fragment: HTML) { output += fragment.value }
    public mutating func appendInterpolation(_ number: Int) { output += String(number) }
    public mutating func appendInterpolation(_ text: String) {
      output += text.replacingOccurrences(of: "&", with: "&amp;")
        .replacingOccurrences(of: "<", with: "&lt;")
        .replacingOccurrences(of: ">", with: "&gt;")
        .replacingOccurrences(of: "\"", with: "&quot;")
        .replacingOccurrences(of: "'", with: "&#39;")
    }
  }
}

@resultBuilder public enum HTMLBuilder {
  public static func buildBlock(_ parts: HTML...) -> HTML { buildArray(parts) }
  public static func buildArray(_ parts: [HTML]) -> HTML { HTML(raw: parts.map(\.value).joined()) }
  public static func buildOptional(_ part: HTML?) -> HTML { part ?? "" }
  public static func buildEither(first: HTML) -> HTML { first }
  public static func buildEither(second: HTML) -> HTML { second }
  public static func buildExpression(_ part: HTML) -> HTML { part }
}
