import Foundation
import SiteCore

struct Article {
  let title: String
  let date: String
  let route: String
  let topic: String
  let summary: String
  let cover: String?
  let isPage: Bool
  let folder: URL
  let body: ArticleBody
  var language = "ru"

  var minutes: Int { max(1, (body.words + 199) / 200) }
  var year: String { String(date.prefix(4)) }
  var dateLabel: String {
    let months = [
      "января", "февраля", "марта", "апреля", "мая", "июня", "июля", "августа", "сентября",
      "октября", "ноября", "декабря",
    ]
    let parts = date.split(separator: "-").compactMap { Int($0) }
    return "\(parts[2]) \(months[parts[1]-1]) \(parts[0])"
  }

  static func load(_ folder: URL, base: BasePath, preview: Bool) throws -> Article? {
    let file = folder.appendingPathComponent("article.md")
    let source = try String(contentsOf: file, encoding: .utf8).replacingOccurrences(
      of: "\r\n", with: "\n")
    guard source.hasPrefix("---\n"), let end = source.range(of: "\n---\n") else {
      throw SiteError("\(file.path): нет заголовка")
    }
    let allowed = [
      "title", "date", "path", "topic", "summary", "cover", "kind", "draft", "language",
    ]
    var fields = [String: String]()
    for line in source[..<end.lowerBound].split(separator: "\n").dropFirst() {
      let pair = line.split(separator: ":", maxSplits: 1).map {
        $0.trimmingCharacters(in: .whitespaces)
      }
      guard pair.count == 2, allowed.contains(pair[0]), fields[pair[0]] == nil, !pair[1].isEmpty
      else { throw SiteError("\(file.path): проверьте строку \(line)") }
      fields[pair[0]] = pair[1]
    }
    guard ["true", "false"].contains(fields["draft"] ?? "false") else {
      throw SiteError("\(file.path): draft должен быть true или false")
    }
    let draft = fields["draft"] == "true"
    if draft && !preview { return nil }
    let calendarDate = Date.ISO8601FormatStyle().year().month().day()
    guard let title = fields["title"], let date = fields["date"], let route = fields["path"],
      date.wholeMatch(of: /[0-9]{4}-[0-9]{2}-[0-9]{2}/) != nil,
      let parsed = try? calendarDate.parse(date), calendarDate.format(parsed) == date,
      ["ru", "en"].contains(fields["language"] ?? "ru"),
      ["article", "page"].contains(fields["kind"] ?? "article")
    else { throw SiteError("\(file.path): проверьте title, date, path, language и kind") }
    try BasePath.validate(route: route)
    let markdown = String(source[end.upperBound...])
    let body = try ArticleBody(markdown, base: base)
    guard body.words > 0 else { throw SiteError("\(file.path): нет текста") }
    return Article(
      title: title, date: date, route: route, topic: fields["topic"] ?? "Заметки",
      summary: fields["summary"] ?? (body.excerpt.isEmpty ? title : body.excerpt),
      cover: fields["cover"], isPage: fields["kind"] == "page",
      folder: folder, body: body, language: fields["language"] ?? "ru")
  }
}
