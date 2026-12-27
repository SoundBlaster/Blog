import SiteCore

struct EndlessAnswers: ProjectSite {
  func pages(in context: ProjectContext) throws -> [Page] {
    let help = try context.documents("support")
    let policy = try context.documents("privacy")
    return [
      page(
        context, title: "A little wonder",
        description:
          "Ask the magic 8-ball a question. Shake for a random answer or try on-device AI in Endless Answers, an entertainment app for adults."
      ) {
        "<main>"
        hero(icon: context.icon)
        #"<section class="features" aria-label="Features">"#
        card(
          "✦", en: "A moment of chance", ru: "Момент случайности",
          detail: "Shake the ball for a playful, random answer.",
          translation: "Встряхните шар, чтобы получить случайный ответ.")
        card(
          "◈", en: "On-device AI", ru: "ИИ на устройстве",
          detail:
            "Download the optional experimental English model and explore questions on your device.",
          translation:
            "Скачайте необязательную экспериментальную модель для вопросов на английском языке.")
        card(
          "☾", en: "Keep perspective", ru: "Сохраняйте критичность",
          detail: "Answers are not advice. Make important decisions with care.",
          translation: "Ответы не являются советом. Принимайте важные решения с осторожностью.")
        "</section></main>"
      },
      page(
        context, "support/", title: "Support",
        description:
          "Learn how to use the ball, switch between answer modes and contact support for Endless Answers."
      ) {
        """
        <main class="legal">
          <p class="eyebrow">\(context.project.name) · Support</p>
          <article data-language="en">
            <h1>How can we help?</h1>
            <p>For help with Endless Answers, email:</p>
            \(contact)
            \(help.en)
          </article>
          <article data-language="ru">
            <h1>Чем можем помочь?</h1>
            <p>По вопросам о Endless Answers напишите:</p>
            \(contact)
            \(help.ru)
          </article>
        </main>
        """
      },
      page(
        context, "privacy/", title: "Privacy",
        description:
          "How Endless Answers stores your question history, generates answers and handles support requests."
      ) {
        """
        <main class="legal">
          <p class="eyebrow">\(context.project.name) · Privacy</p>
          <article data-language="en"><h1>Privacy policy</h1>\(policy.en)</article>
          <article data-language="ru"><h1>Политика конфиденциальности</h1>\(policy.ru)</article>
        </main>
        """
      },
    ]
  }

  private var contact: HTML {
    #"<p class="contact"><a href="mailto:Egor.Merkushev@yandex.ru">Egor.Merkushev@yandex.ru</a></p>"#
  }

  private func page(
    _ context: ProjectContext, _ path: String = "", title: String, description: String,
    @HTMLBuilder content: () -> HTML
  ) -> Page {
    context.page(
      path, title: "\(title) — \(context.project.name)", description: description,
      viewport: "width=device-width,initial-scale=1"
    ) {
      """
      <meta name="theme-color" content="#09070e">
      <link rel="stylesheet" href="\(context.href("styles.css"))">
      <script src="\(context.href("language.js"))" defer></script>
      """
    } body: {
      """
      <div class="wrap">
        <header class="topbar">
          <a class="brand" data-internal href="\(context.href())"><b>✦</b> \(context.project.name.uppercased())</a>
          <nav class="language" aria-label="Language"><a href="?lang=en" lang="en">EN</a><a href="?lang=ru" lang="ru">RU</a></nav>
        </header>
      """
      content()
      """
        <footer>
          <span>© 2026 Egor Merkushev</span>
          <a data-internal data-en="Privacy" data-ru="Конфиденциальность" href="\(context.href("privacy/"))">Privacy</a>
          <a data-internal data-en="Support" data-ru="Поддержка" href="\(context.href("support/"))">Support</a>
        </footer>
      </div>
      """
    }
  }

  private func hero(icon: String) -> HTML {
    let alt = "A dark magic 8-ball with a glowing blue answer window"
    return """
      <section class="hero">
        <div>
          <div data-language="en">
            <p class="eyebrow">A little wonder for your day</p>
            <h1>Ask with<br>intent.</h1>
            <p class="lead">A little magic 8-ball for the questions on your mind. Shake for a random answer, or explore a question with optional on-device AI.</p>
            <p>For entertainment only · Intended for adults</p>
          </div>
          <div data-language="ru">
            <p class="eyebrow">Немного волшебства на каждый день</p>
            <h1>Задайте<br>свой вопрос.</h1>
            <p class="lead">Волшебный шар для вопросов, которые не дают покоя. Встряхните его для случайного ответа или попробуйте необязательную модель ИИ на устройстве.</p>
            <p>Для развлечения · Для взрослых</p>
          </div>
        </div>
        <img class="hero-art" src="\(icon)" alt="\(alt)" data-alt-en="\(alt)"
          data-alt-ru="Тёмный волшебный шар с сияющим синим окошком ответа" width="1024" height="1024">
      </section>
      """
  }

  private func card(_ glyph: String, en: String, ru: String, detail: String, translation: String)
    -> HTML
  {
    """
    <div class="card">
      <div data-language="en"><h2>\(glyph) &nbsp;\(en)</h2><p>\(detail)</p></div>
      <div data-language="ru"><h2>\(glyph) &nbsp;\(ru)</h2><p>\(translation)</p></div>
    </div>
    """
  }
}
