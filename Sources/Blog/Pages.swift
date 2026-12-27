import Foundation
import SiteCore

extension Layout {
  func home(feature: Article, posts: [Article]) -> Page {
    let recent = posts.filter { $0.route != feature.route }
    let headline = feature.title.replacingOccurrences(of: " за ", with: " за\u{a0}")
      .replacingOccurrences(of: " к ", with: " к\u{a0}")
    let action = feature.topic == "Эссе" ? "Читать эссе" : "Читать статью"
    return Page("/") {
      document(
        "", active: "/",
        description: "Блог Егора Меркушева о разработке, технологиях и собственных проектах."
      ) {
        "<div class=\"wrap\">"
        """
        <a class="lead" href="\(base(feature.route))">
          <div class="intro">\(meta(feature))<h1>\(headline)</h1>
          <p>\(feature.summary)</p>
          <span class="action">\(action) \(Self.arrow)</span></div>
          \(cover(feature))
        </a>
        <section><div class="section-head"><h2>Последние статьи</h2>
        <a href="\(base("/archive/"))">Весь архив \(Self.arrow)</a></div>
        <div class="cards">
        """
        for post in recent.prefix(3) {
          """
          <a class="card" href="\(base(post.route))">
          \(cover(post))\(meta(post,compact:true))
          <h3>\(post.title)</h3><p>\(post.summary)</p></a>
          """
        }
        "</div>"
        for post in recent.dropFirst(3).prefix(5) { row(post) }
        """
        <a class="more" href="\(base("/archive/"))">Все статьи \(Self.arrow)</a></section>
        </div>
        """
      }
    }
  }

  func archive(_ posts: [Article]) -> Page {
    let years = Set(posts.map(\.year)).sorted(by: >)
    return Page("/archive/") {
      document(
        "Архив", active: "/archive/",
        description:
          "Статьи Егора Меркушева по годам. Swift, разработка под платформы Apple, дизайн и инженерные заметки."
      ) {
        "<div class=\"wrap listing\"><h1>Архив <sup>\(posts.count)</sup></h1>"
        "<nav class=\"years\" aria-label=\"Годы\">"
        for year in years { "<a href=\"#y\(year)\">\(year)</a>" }
        "</nav>"
        for year in years {
          "<section id=\"y\(year)\"><h2>\(year)</h2>"
          for post in posts where post.year == year { row(post) }
          "</section>"
        }
        "</div>"
      }
    }
  }

  func projects(_ pages: [Article]) -> Page {
    Page("/projects/") {
      document(
        "Проекты", active: "/projects/",
        description:
          "Проекты Егора Меркушева. SpecGraph, BuildHunter и приложения для Mac, iPhone, iPad и Apple TV."
      ) {
        "<div class=\"wrap listing\"><h1>Проекты</h1><div class=\"projects\">"
        for project in Project.all {
          """
          <a class="project" href="\(project.href(base))">
          <img alt="" width="76" height="76" src="\(base(project.icon))">
          <div><h2>\(project.name)</h2><p>\(project.summary)</p></div>\(Self.arrow)</a>
          """
        }
        "</div>"
        if !pages.isEmpty {
          "<h2>Из архива</h2>"
          for item in pages { row(item) }
        }
        "</div>"
      }
    }
  }

  func article(_ item: Article, next: Article?) -> Page {
    Page(item.route) {
      document(item.title, active: "", description: item.summary, article: item) {
        """
        <article class="wrap reading"><div class="prose">
        \(meta(item))<h1>\(item.title)</h1>\(cover(item))
        \(item.body.html)</div>
        """
        if let next {
          """
          <a class="next" href="\(base(next.route))"><small>Далее</small>
          <span>\(next.title) \(Self.arrow)</span></a>
          """
        }
        "</article>"
      }
    }
  }
}

struct Project {
  let route, name, icon, summary: String
  func href(_ base: BasePath) -> String {
    route.hasPrefix("https://") ? route : base(route)
  }

  static let all = [
    Project(
      route: "https://github.com/0al-spec/SpecGraph", name: "SpecGraph",
      icon: "/assets/specgraph.svg?v=2",
      summary: "От замысла продукта к графу проверяемых спецификаций. GitHub ↗"),
    Project(
      route: "/buildhunter/", name: "BuildHunter", icon: "/assets/buildhunter.png",
      summary: "Поиск кэшей и артефактов сборки на Mac."),
    Project(
      route: "/markermap/", name: "MarkerMap", icon: "/markermap/media/icon.png",
      summary: "Сортировка маркеров по цвету с помощью фотографии."),
    Project(
      route: "/7of10/", name: "7 из 10", icon: "/7of10/assets/apple-touch-icon.png",
      summary: "Сжатие фотографий на iPhone и iPad."),
    Project(
      route: "/dreams/", name: "Dreams", icon: "/dreams/assets/dreams-icon.png",
      summary: "Цифровой дождь для Apple TV."),
    Project(
      route: "/voxelrace/", name: "Voxel Race", icon: "/voxelrace/assets/app-icon.png",
      summary: "Гонки в воксельном мире."),
    Project(
      route: "/fkpm2/", name: "Потешки 2", icon: "/fkpm2/assets/icon.png",
      summary: "Сборник детских стихов и потешек."),
    Project(
      route: "/8ball/", name: "Endless Answers", icon: "/8ball/assets/oracle.png",
      summary: "Шар предсказаний."),
  ]
}
