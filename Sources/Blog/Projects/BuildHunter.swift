import SiteCore

struct BuildHunter: ProjectSite {
  private let repository = "https://github.com/SoundBlaster/BuildHunter"

  func pages(in context: ProjectContext) throws -> [Page] {
    [
      page(
        context, title: "Find the space your builds left behind",
        description: "BuildHunter finds and measures development caches and build artifacts."
      ) {
        landing(context)
      },
      try document(
        context, "support", eyebrow: "We’re here to help", title: "Support", russian: "Поддержка",
        description:
          "Get help with BuildHunter on macOS, report an issue on GitHub or contact the developer."),
      try document(
        context, "privacy", eyebrow: "Your data", title: "Privacy", russian: "Конфиденциальность",
        description:
          "How BuildHunter scans folders on your Mac and handles access to your files and project data."
      ),
    ]
  }

  private func page(
    _ context: ProjectContext, path: String = "", title: String, description: String,
    @HTMLBuilder content: () -> HTML
  ) -> Page {
    let project = context.project
    let support = context.href("support/")
    let privacy = context.href("privacy/")
    return Page(project.route + path) {
      """
      <!doctype html>
      <html lang="en"><head>
      <meta charset="utf-8">
      <meta name="viewport" content="width=device-width,initial-scale=1">
      <meta name="description" content="\(description)">
      <title>\(title) — \(project.name)</title>
      <link rel="icon" href="\(context.icon)">
      <link rel="stylesheet" href="\(context.href("style.css?v=de0fc80f0117"))">
      </head><body>
      <header class="wrap">
        <a class="brand" data-language-link href="\(context.href())"><img src="\(context.icon)" alt="">\(project.name)</a>
        <nav>
          <a class="navlink" data-language-link href="\(support)">Support</a>
          <a class="navlink" data-language-link href="\(privacy)">Privacy</a>
          <a class="navlink" href="\(repository)">GitHub ↗</a>
          <button type="button" data-toggle aria-label="Switch language">RU</button>
        </nav>
      </header>
      """
      content()
      """
      <footer class="wrap">
        <span>© 2026 Egor Merkushev · \(project.name)</span>
        <div>
          <a data-language-link href="\(support)">Support</a>
          <a data-language-link href="\(privacy)">Privacy</a>
          <a href="https://www.apple.com/legal/internet-services/itunes/dev/stdeula/">Apple EULA</a>
        </div>
      </footer>
      <script src="\(context.href("lang.js"))" defer></script>
      </body></html>
      """
    }
  }

  private func document(
    _ context: ProjectContext, _ name: String, eyebrow: String, title: String, russian: String,
    description: String
  ) throws -> Page {
    let en = try context.document(name, language: "en")
    let ru = try context.document(name, language: "ru")
    return page(context, path: name + "/", title: title, description: description) {
      """
      <main class="wrap prose">
        <div class="eyebrow">\(eyebrow)</div>
        <h1 data-lang="en">\(title)</h1>
        <h1 data-lang="ru" hidden>\(russian)</h1>
        <div data-lang="en">\(en)</div>
        <div data-lang="ru" hidden>\(ru)</div>
      </main>
      """
    }
  }

  private func landing(_ context: ProjectContext) -> HTML {
    """
    <main class="wrap">
    <section class="hero">
      <div class="eyebrow">The developer’s disk companion</div>
      <h1 data-lang="en">Your disk has a<br>few secrets.</h1>
      <h1 data-lang="ru" hidden>Ваш диск хранит<br>пару секретов.</h1>
      <p class="lead" data-lang="en">Build caches pile up quietly. BuildHunter finds the artifacts hiding in your projects and shows you where your space went.</p>
      <p class="lead" data-lang="ru" hidden>Кэши сборки незаметно занимают место. BuildHunter находит артефакты в проектах и показывает, куда делся диск.</p>
      <div class="actions">
        <a class="cta" href="\(repository)/releases/tag/v0.1.1">
          <span data-lang="en">Download preview ↗</span>
          <span data-lang="ru" hidden>Скачать preview ↗</span>
        </a>
        <a class="cta ghost" href="https://testflight.apple.com/join/UuRDQn41">
          <span data-lang="en">Try on TestFlight ↗</span>
          <span data-lang="ru" hidden>Попробовать в TestFlight ↗</span>
        </a>
        <a class="cta ghost" href="\(repository)">GitHub</a>
      </div>
      <p class="caption" data-lang="en">macOS 26+ · Apple Silicon · Signed and notarized</p>
      <p class="caption" data-lang="ru" hidden>macOS 26+ · Apple Silicon · Подписано и нотарифицировано</p>
    </section>
    <img class="shot" src="\(context.href("assets/screenshot.png"))" alt="BuildHunter artifact diagram and scan results" width="1800" loading="eager">
    <section class="sections">
      <div>
        <span class="eyebrow">01 / See the whole picture</span>
        <h2 data-lang="en">From clutter to clarity.</h2>
        <h2 data-lang="ru" hidden>Порядок начинается с обзора.</h2>
      </div>
      <div>
        <p data-lang="en">Scan a folder for Swift, Rust and Python build outputs and caches. Explore an interactive diagram, sort findings by size and open them in Finder. BuildHunter reads files; it never deletes them.</p>
        <p data-lang="ru" hidden>Просканируйте папку и найдите артефакты и кэши Swift, Rust и Python. Изучайте интерактивную диаграмму, сортируйте результаты и открывайте их в Finder. BuildHunter только читает файлы и ничего не удаляет.</p>
      </div>
    </section>
    <section class="sections">
      <div>
        <span class="eyebrow">02 / For you and your agent</span>
        <h2 data-lang="en">A good nose for the terminal, too.</h2>
        <h2 data-lang="ru" hidden>Хорошее чутьё и в терминале.</h2>
      </div>
      <div>
        <p data-lang="en">The GitHub app includes a CLI with JSON output, ready for your scripts or coding agent. Make it your own with JSON templates in the app.</p>
        <p data-lang="ru" hidden>В GitHub-версии есть CLI с выводом JSON для скриптов и coding agents. Собственные JSON-шаблоны можно подключать в приложении.</p>
        <div class="terminal">/Applications/BuildHunter.app/Contents/MacOS/<br>build-hunter ~/Development --json</div>
        <p class="caption" data-lang="en">Custom templates are currently available in the app; CLI uses built-in rules.</p>
        <p class="caption" data-lang="ru" hidden>Свои шаблоны пока доступны в приложении; CLI использует встроенные правила.</p>
      </div>
    </section>
    </main>
    """
  }
}
