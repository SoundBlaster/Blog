import SiteCore

struct FunnyKidsPoems: ProjectSite {
  private let beta = "https://testflight.apple.com/join/L5IHdDOJ"

  func pages(in context: ProjectContext) throws -> [Page] {
    let policy = try context.documents("privacy")
    let head: HTML = """
      <meta name="theme-color" content="#f8f4ea">
      <link rel="icon" href="\(context.icon)" type="image/png">
      <link rel="stylesheet" href="\(context.href("styles.css"))">
      """
    return [
      context.page(
        title: "\(context.project.name) · Funny Kids Poems 2",
        description:
          "Потешки 2 / Funny Kids Poems 2 — интерактивная книга со стихами, музыкой и живыми иллюстрациями для iPhone и iPad.",
        language: "ru"
      ) {
        head
      } body: {
        """
        <header class="topbar wrap">
          <a class="brand" href="\(context.href())">Funny Kids Poems 2</a>
          <a href="\(context.href("privacy.html"))">Приватность / Privacy</a>
        </header>
        <main class="wrap">
          <section class="hero" aria-labelledby="title">
            <img class="app-icon" src="\(context.icon)" alt="Иконка приложения Потешки 2" width="176" height="176">
            <p class="eyebrow">Интерактивная книга для iPhone и iPad</p>
            <h1 id="title">\(context.project.name)</h1>
            <p class="lead">Стихи, которые оживают</p>
            <p class="intro">Лягушка на кувшинке, игрушки и другие герои ждут маленьких читателей. Касайтесь иллюстраций, слушайте стихи и играйте вместе.</p>
            <ul class="features" aria-label="О книге">
              <li>12 интерактивных страниц</li>
              <li>Русский и English</li>
              <li>Озвучка и музыка</li>
            </ul>
            <a class="button" href="\(beta)">Открыть TestFlight <span aria-hidden="true">↗</span></a>
            <p class="caption">Бета-версия. Доступность сборок отображается в TestFlight.</p>
          </section>
          <section class="english" lang="en" aria-labelledby="english-title">
            <p class="eyebrow">English</p>
            <h2 id="english-title">Funny Kids Poems 2</h2>
            <p>An interactive picture book with 12 playful pages, poems, narration and music. Touch the characters, explore the illustrations and switch between English and Russian. Made for iPhone and iPad.</p>
            <p><a href="\(beta)">Open the beta in TestFlight ↗</a> · Build availability is shown in TestFlight.</p>
          </section>
        </main>
        <footer class="wrap footer">
          <span>© 2026 Егор Меркушев / Egor Merkushev</span>
          <nav aria-label="Полезные ссылки">
            <a href="\(context.href("privacy.html"))">Privacy Policy</a>
            <a href="mailto:egor.merkushev@yandex.ru">Поддержка / Support</a>
          </nav>
        </footer>
        """
      },
      context.page(
        "privacy.html", title: "Privacy Policy · \(context.project.name) / Funny Kids Poems 2",
        description:
          "Политика конфиденциальности приложения Потешки 2 / Funny Kids Poems 2 и этого сайта. Privacy Policy in Russian and English.",
        language: "ru"
      ) {
        head
      } body: {
        """
        <header class="topbar wrap">
          <a class="brand" href="\(context.href())">← Funny Kids Poems 2</a>
          <nav aria-label="Язык / Language"><a href="#russian">Русский</a><a href="#english" lang="en">English</a></nav>
        </header>
        <main class="wrap policy">
          <section id="russian" lang="ru" aria-labelledby="ru-title">
            <p class="eyebrow">Обновлено 15 октября 2026</p>
            <h1 id="ru-title">Политика конфиденциальности</h1>
            \(policy.ru)
          </section>
          <section id="english" lang="en" aria-labelledby="en-title">
            <p class="eyebrow">Updated October 15, 2026</p>
            <h2 class="policy-title" id="en-title">Privacy Policy</h2>
            \(policy.en)
          </section>
        </main>
        <footer class="wrap footer"><a href="\(context.href())">← На главную / Back to the book</a><span>© 2026 Egor Merkushev</span></footer>
        """
      },
    ]
  }
}
