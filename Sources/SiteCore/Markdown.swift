import Foundation
import Markdown

/// A Markdown document with stable per-document section identifiers.
/// Raw tags in editorial content are text. Trusted embeds belong in a Swift page.
public struct ArticleBody {
  public struct Section {
    public let id: String
    public let title: String
  }
  public let sections: [Section]
  public let html: HTML
  public let words: Int

  public init(
    _ source: String, base: BasePath,
    afterSection: (Section) -> HTML = { _ in "" }
  ) throws {
    let document = Document(parsing: source)
    words = source.split(whereSeparator: \.isWhitespace).count
    var headings: [Section] = []
    var parts: [HTML] = []
    for node in document.children {
      if let heading = node as? Heading, heading.level == 2 {
        if let previous = headings.last { parts.append(afterSection(previous)) }
        let section = Section(id: "section-\(headings.count + 1)", title: heading.plainText)
        headings.append(section)
        parts.append("<h2 id=\"\(section.id)\">\(try Self.children(node, base))</h2>")
      } else {
        parts.append(try Self.render(node, base))
      }
    }
    if let last = headings.last { parts.append(afterSection(last)) }
    sections = headings
    html = HTMLBuilder.buildArray(parts)
  }

  private static func children(_ node: any Markup, _ base: BasePath) throws -> HTML {
    HTMLBuilder.buildArray(try node.children.map { try render($0, base) })
  }

  private static func render(_ node: any Markup, _ base: BasePath) throws -> HTML {
    let body = try children(node, base)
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
