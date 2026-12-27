import Foundation
import Markdown

/// A Markdown document with stable per-document section identifiers.
/// Raw tags in editorial content are text. Trusted embeds belong in a Swift page.
public struct ArticleBody {
  public enum Style {
    case article
    /// Preserve the supplied punctuation and the compact lists used by product pages.
    case project
  }

  public struct Section {
    public let id: String
    public let title: String
  }
  public let sections: [Section]
  public let html: HTML
  public let words: Int
  private let document: Document
  private let base: BasePath

  public var excerpt: String {
    let paragraphs = document.children.compactMap { ($0 as? Paragraph)?.plainText }
    let text = paragraphs.joined(separator: " ").split(whereSeparator: \.isWhitespace).joined(
      separator: " ")
    guard text.count > 165 else { return text }
    let start = text.prefix(162)
    return String(start.prefix(upTo: start.lastIndex(of: " ") ?? start.endIndex)) + "…"
  }

  public func markdown(at url: URL) -> String {
    var rewriter = ExportLinks(base: base, url: url)
    return rewriter.visit(document)?.format(
      options: .init(orderedListNumerals: .incrementing(start: 1))) ?? ""
  }

  /// Short answers for a custom disclosure layout. Require one paragraph per question
  /// so an unpaired heading or extra block cannot silently disappear from the page.
  public static func questions(_ source: String, base: BasePath) throws -> [(
    title: String, answer: HTML
  )] {
    let blocks = Array(Document(parsing: source, options: .disableSmartOpts).children)
    guard !blocks.isEmpty, blocks.count.isMultiple(of: 2) else {
      throw SiteError("Expected a heading and a paragraph for each question")
    }
    return try stride(from: 0, to: blocks.count, by: 2).map { i in
      guard let heading = blocks[i] as? Heading, heading.level == 2,
        !heading.plainText.isEmpty, let answer = blocks[i + 1] as? Paragraph
      else { throw SiteError("Invalid question \(i / 2 + 1)") }
      return (heading.plainText, try children(answer, base))
    }
  }

  public init(
    _ source: String, base: BasePath, sectionIDPrefix: String = "", style: Style = .article,
    afterSection: (Section) -> HTML = { _ in "" }
  ) throws {
    self.base = base
    document = Document(parsing: source, options: style == .project ? .disableSmartOpts : [])
    words = source.split(whereSeparator: \.isWhitespace).count
    var headings: [Section] = []
    var parts: [HTML] = []
    for node in document.children {
      if let heading = node as? Heading, heading.level == 2 {
        if let previous = headings.last { parts.append(afterSection(previous)) }
        let section = Section(
          id: "\(sectionIDPrefix)section-\(headings.count + 1)", title: heading.plainText)
        headings.append(section)
        parts.append("<h2 id=\"\(section.id)\">\(try Self.children(node, base))</h2>")
      } else {
        parts.append(try Self.render(node, base, style: style))
      }
    }
    if let last = headings.last { parts.append(afterSection(last)) }
    sections = headings
    html = HTMLBuilder.buildArray(parts)
  }

  private static func children(_ node: any Markup, _ base: BasePath, style: Style = .article) throws
    -> HTML
  {
    HTMLBuilder.buildArray(try node.children.map { try render($0, base, style: style) })
  }

  private static func render(_ node: any Markup, _ base: BasePath, style: Style) throws -> HTML {
    if style == .project, node is ListItem, node.childCount == 1,
      let paragraph = node.child(at: 0) as? Paragraph
    {
      return "<li>\(try children(paragraph, base, style: style))</li>"
    }
    let body = try children(node, base, style: style)
    switch node {
    case let t as Text: return "\(t.string)"
    case let t as InlineCode: return "<code>\(t.code)</code>"
    case let t as CodeBlock: return "<pre tabindex=\"0\"><code>\(t.code)</code></pre>"
    case let t as HTMLBlock: return "\(t.rawHTML)"
    case let t as InlineHTML: return "\(t.rawHTML)"
    case let l as Link:
      return "<a href=\"\(try base.link(l.destination ?? ""))\">\(body)</a>"
    case let i as Image:
      return
        "<img loading=\"lazy\" src=\"\(try base.link(i.source ?? ""))\" alt=\"\(i.plainText)\">"
    case let h as Heading:
      let level = max(2, h.level)
      return "<h\(level)>\(body)</h\(level)>"
    case is Paragraph: return "<p>\(body)</p>"
    case is Emphasis: return "<em>\(body)</em>"
    case is Strong: return "<strong>\(body)</strong>"
    case is Strikethrough: return "<del>\(body)</del>"
    case is BlockQuote: return "<blockquote>\(body)</blockquote>"
    case is UnorderedList: return "<ul>\(body)</ul>"
    case let list as OrderedList: return "<ol start=\"\(Int(list.startIndex))\">\(body)</ol>"
    case is ListItem: return "<li>\(body)</li>"
    case is ThematicBreak: return "<hr>"
    case is LineBreak: return "<br>"
    case is SoftBreak: return "\n"
    case is Table: return "<div class=\"table\"><table>\(body)</table></div>"
    case is Table.Head: return "<thead><tr>\(body)</tr></thead>"
    case is Table.Body: return "<tbody>\(body)</tbody>"
    case is Table.Row: return "<tr>\(body)</tr>"
    case is Table.Cell:
      return node.parent is Table.Head ? "<th>\(body)</th>" : "<td>\(body)</td>"
    default: return body
    }
  }
}

/// Reuse the parsed tree so code samples that look like links remain literal.
private struct ExportLinks: MarkupRewriter {
  let base: BasePath
  let url: URL

  private func absolute(_ value: String?) -> String? {
    guard let value, URLComponents(string: value)?.scheme == nil else { return value }
    let target = value.hasPrefix("/") ? base(value) : value
    return URL(string: target, relativeTo: url)?.absoluteURL.absoluteString ?? value
  }

  mutating func visitLink(_ link: Link) -> Markup? {
    var result = link
    result.destination = absolute(link.destination)
    return defaultVisit(result)
  }

  mutating func visitImage(_ image: Image) -> Markup? {
    var result = image
    result.source = absolute(image.source)
    return result
  }
}
