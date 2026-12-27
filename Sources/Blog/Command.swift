import ArgumentParser
import Foundation
import SiteCore

extension PublicationMode: ExpressibleByArgument {}

@main
struct Command: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "blog", abstract: "Сборка статического блога",
    subcommands: [Build.self, Check.self, New.self])

  struct Options: ParsableArguments {
    @Option(help: "URL-префикс на хостинге, например /new-blog или /.")
    var basePath: String?
    @Option(help: "Режим сборки. По умолчанию staging.")
    var mode: PublicationMode?
    @Flag(help: "Включить локальные рукописи и черновики.")
    var preview = false

    func publication() throws -> Publication {
      guard !preview || mode == nil || mode == .preview else {
        throw ValidationError("--preview conflicts with --mode staging or production")
      }
      return try Publication(mode ?? (preview ? .preview : .staging), prefix: basePath)
    }

    func site() throws -> Site {
      let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
      return try Blog(root: root, publication: publication()).makeSite()
    }
  }

  struct Build: ParsableCommand {
    @OptionGroup var options: Options
    mutating func run() throws {
      guard let root = ProcessInfo.processInfo.environment["BLOG_BUILD_ROOT"] else {
        throw ValidationError("Используйте ./blog build для выбора проверенной папки сборки.")
      }
      let site = try options.site()
      let folder = try URL(fileURLWithPath: root).appendingPathComponent(
        options.publication().mode.outputDirectory)
      try site.publish(in: folder)
      print("\(site.count) файлов → \(folder.path)/public\(site.base.prefix)/")
    }
  }

  struct Check: ParsableCommand {
    @OptionGroup var options: Options
    mutating func run() throws {
      let site = try options.site()
      try site.validate()
      print("Проверено файлов: \(site.count)")
    }
  }

  struct New: ParsableCommand {
    @Argument(help: "Название статьи") var title: String
    @Option(help: "Короткое имя папки и URL") var slug: String?
    mutating func run() throws {
      let name =
        slug
        ?? title.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).joined(
          separator: "-")
      guard !name.isEmpty, !name.contains("/"), !title.contains(where: \.isNewline),
        !title.trimmingCharacters(in: .whitespaces).isEmpty
      else { throw ValidationError("Проверьте заголовок и slug.") }
      try BasePath.validate(route: "/\(name)/")
      let folder = URL(fileURLWithPath: "Content/Articles").appendingPathComponent(name)
      let date = Date.now.formatted(
        Date.ISO8601FormatStyle(timeZone: .current).year().month().day())
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
      let text = """
        ---
        title: \(title)
        date: \(date)
        path: /\(name)/
        topic: Заметки
        draft: true
        ---

        Первый абзац.
        """
      let file = folder.appendingPathComponent("article.md")
      try Data((text + "\n").utf8).write(to: file, options: .withoutOverwriting)
      print(file.path)
    }
  }
}
