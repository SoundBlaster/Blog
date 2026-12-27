import SiteCore

struct MarkerMap: ProjectSite {
  private let store = "https://apps.apple.com/app/id6849642815"
  private let beta = "https://testflight.apple.com/join/RJ7fU7ds"
  private let email = "egor.merkushev@yandex.ru"

  func pages(in context: ProjectContext) throws -> [Page] {
    let policy = try context.documents("privacy")
    let answers = try questions(context)
    let contact: HTML = "<a class=\"more\" href=\"mailto:\(email)\">\(email)</a>"
    return [
      page(
        context, title: "Sort your markers by color", russian: "Разложите маркеры по цветам",
        description:
          "Turn a photo of your marker case into a color gradient. Follow the swaps on iPhone, iPad or Mac."
      ) {
        "<main>"
        hero
        tour
        "</main>"
        demoDialog
      },
      page(
        context, "support/", title: "Support", russian: "Поддержка",
        description:
          "How to photograph your markers, adjust the grid, edit codes and contact MarkerMap support."
      ) {
        """
        <main class="wrap help">
          <h1><span lang="en">Support</span><span lang="ru">Поддержка</span></h1>
          <section class="photo-tips">
            <h2><span lang="en">Get a clear photo</span><span lang="ru">Как снять коробку</span></h2>
            <div class="examples">
              <figure class="good">
                <img src="../media/overhead.jpg" width="900" height="810" alt="">
                <figcaption><span lang="en">All four corners in view</span><span lang="ru">Все углы в кадре</span></figcaption>
              </figure>
              <figure class="good">
                <img src="../markers.jpg" width="900" height="810" alt="">
                <figcaption><span lang="en">Readable codes</span><span lang="ru">Видны номера</span></figcaption>
              </figure>
              <figure class="bad">
                <img src="../media/glare.jpg" width="900" height="810" alt="">
                <figcaption><span lang="en">Avoid glare</span><span lang="ru">Избегайте бликов</span></figcaption>
              </figure>
            </div>
            <p lang="en">Tap + and photograph the caps from directly above, or choose an existing photo. Include all four edges of the tray. Use soft light. If glare covers the codes, move the light or turn the case.</p>
            <p lang="ru">Нажмите «+» и снимите маркеры сверху или выберите готовое фото. В кадр должны попасть все края подставки. Лучше всего работает рассеянный свет. Если блики перекрывают цифры, сдвиньте источник света или поверните коробку.</p>
          </section>
          <section class="questions">
            <h2><span lang="en">Common questions</span><span lang="ru">Частые вопросы</span></h2>
            \(answers)
          </section>
          <section class="contact">
            <h2><span lang="en">Report an issue</span><span lang="ru">Сообщить о проблеме</span></h2>
            <p lang="en">Include your device model, operating system, app version and the steps that led to the problem. Remove personal details from any screenshots. To report a problem in the beta, open MarkerMap in TestFlight and choose Send Beta Feedback.</p>
            <p lang="ru">Укажите модель устройства, версию системы и MarkerMap и опишите, что произошло. При необходимости приложите снимок без личных данных. Для обращения через TestFlight откройте MarkerMap в TestFlight и выберите отправку отзыва.</p>
            <a class="more" href="mailto:\(email)">\(email) ↗</a>
          </section>
        </main>
        """
      },
      page(
        context, "privacy/", title: "Privacy policy", russian: "Конфиденциальность",
        description: "How MarkerMap processes photos on device and how to delete your saved sets."
      ) {
        """
        <main class="wrap policy">
          <h1><span lang="en">Privacy policy</span><span lang="ru">Конфиденциальность</span></h1>
          <article lang="en">\(policy.en)\(contact)</article>
          <article lang="ru">\(policy.ru)\(contact)</article>
        </main>
        """
      },
    ]
  }

  private func questions(_ context: ProjectContext) throws -> HTML {
    let en = try ArticleBody.questions(
      context.source("support", language: "en"), base: context.base)
    let ru = try ArticleBody.questions(
      context.source("support", language: "ru"), base: context.base)
    guard en.count == ru.count else {
      throw SiteError("MarkerMap FAQ translations are out of sync")
    }
    return HTML {
      for (english, russian) in zip(en, ru) {
        """
        <details>
          <summary><span lang="en">\(english.title)</span><span lang="ru">\(russian.title)</span></summary>
          <p lang="en">\(english.answer)</p>
          <p lang="ru">\(russian.answer)</p>
        </details>
        """
      }
    }
  }

  private func page(
    _ context: ProjectContext, _ path: String = "", title: String, russian: String,
    description: String, @HTMLBuilder content: () -> HTML
  ) -> Page {
    // site.js recognises index.html and removes it after attaching the language.
    let name = context.project.name
    let home = context.href("index.html")
    let how = path.isEmpty ? "#how" : home + "#how"
    let support = context.href("support/index.html")
    let privacy = context.href("privacy/index.html")
    let selected: HTML = #" aria-current="page""#
    return context.page(
      path, title: "\(name) · \(title)", description: description,
      bodyAttributes: " data-title-ru=\"\(name) · \(russian)\""
    ) {
      """
      <meta name="theme-color" content="#fffcf6">
      <link rel="icon" href="\(context.icon)">
      <link rel="stylesheet" href="\(context.href("style.css"))">
      <script src="\(context.href("site.js"))"></script>
      """
    } body: {
      """
      <span id="ru" hidden></span><span id="en" hidden></span>
      <header class="wrap mast">
        <a class="brand" href="\(home)"><img src="\(context.icon)" width="46" height="46" alt="">\(name)</a>
        <nav id="links">
          <a href="\(how)"><span lang="en">How it works</span><span lang="ru">Как это работает</span></a>
          <a href="\(support)"\(path == "support/" ? selected : "")><span lang="en">Support</span><span lang="ru">Поддержка</span></a>
          <a href="\(privacy)"\(path == "privacy/" ? selected : "")><span lang="en">Privacy</span><span lang="ru">Конфиденциальность</span></a>
        </nav>
        <div class="languages">
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
            <circle cx="12" cy="12" r="10"/><ellipse cx="12" cy="12" rx="4.4" ry="10"/><path d="M2 12h20"/>
          </svg>
          <a href="#en" hreflang="en" aria-label="English">EN</a><span>/</span><a href="#ru" hreflang="ru" aria-label="Русский">RU</a>
        </div>
        <button class="menu" aria-controls="links" aria-expanded="false">
          <span class="sr" lang="en">Menu</span><span class="sr" lang="ru">Меню</span>
          <svg width="24" height="24" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" aria-hidden="true">
            <path d="M3 8h18"/><path d="M3 16h18"/>
          </svg>
        </button>
      </header>
      """
      content()
      """
      <footer class="wrap foot">
        <a class="brand" href="\(home)"><img src="\(context.icon)" width="34" height="34" alt="">\(name)</a>
        <span>© Egor Merkushev</span>
        <a href="\(support)"><span lang="en">Support</span><span lang="ru">Поддержка</span></a>
        <a href="\(privacy)"><span lang="en">Privacy policy</span><span lang="ru">Конфиденциальность</span></a>
        <a href="mailto:\(email)">\(email)</a>
      </footer>
      """
    }
  }

  private var hero: HTML {
    """
    <section class="wrap hero" aria-labelledby="headline">
      <div class="intro">
        <h1 id="headline">
          <span lang="en"><span class="wide">Sort your<br>markers</span><span class="small">Sort markers</span><br>by <span class="ink">color.</span></span>
          <span lang="ru"><span class="wide">Разложите<br>маркеры</span><span class="small">Маркеры</span><br>по <span class="ink">цветам.</span></span>
        </h1>
        <p lang="en">Take a photo of your markers. MarkerMap creates a smooth gradient and shows you which pairs to swap, step by step.</p>
        <p lang="ru">Снимите коробку сверху. MarkerMap соберёт градиент и покажет, какие маркеры поменять местами.</p>
      </div>
      <figure class="example">
        <div class="tray">
          <div class="art">
            <img src="media/ordered.webp" width="1800" height="1584" alt="" fetchpriority="high">
            <img class="mixed" src="media/mixed.webp" width="1800" height="1584" alt="" fetchpriority="low">
          </div>
          <svg class="doodles" viewBox="0 0 800 704" fill="none" aria-hidden="true">
            <g stroke-linecap="round" stroke-width="9">
              <path stroke="#ff486e" d="M252 41l-27-15M273 21l-9-17M301 18l7-14"/>
              <path stroke="#6b55ec" d="M652 128l24-22M663 150l36-5M665 172l19 8"/>
            </g>
            <path fill="#ffb712" d="M106 123q8 37 38 40-31 6-38 40-7-34-38-40 31-4 38-40Z"/>
            <path fill="#ffb712" d="M142 102q4 16 17 18-14 3-17 18-3-15-17-18 14-3 17-18Z"/>
            <path fill="#9f73ff" d="M733 527q5 29 30 33-24 4-30 34-5-29-30-34 25-4 30-33Z"/>
          </svg>
        </div>
        <figcaption>
          <span class="sr" lang="en">The same 54 markers in two arrangements</span>
          <span class="sr" lang="ru">Две раскладки одних и тех же 54 маркеров</span>
          <div class="modes">
            <button data-view="mixed" aria-pressed="false">
              <svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                <path d="M3 6h2q3 0 5 3m4 6q2 3 5 3h2m-3-3 3 3-3 3M3 18h2c6 0 8-12 14-12h2m-3-3 3 3-3 3"/>
              </svg>
              <span lang="en">Shuffled</span><span lang="ru">Вразброс</span>
            </button>
            <button data-view="ordered" aria-pressed="true">
              <svg viewBox="0 0 24 24" width="21" height="21" aria-hidden="true">
                <rect fill="#ff466e" x="1" y="3" width="4.8" height="18" rx="2.4"/><rect fill="#ffb314" x="6.8" y="3" width="4.8" height="18" rx="2.4"/>
                <rect fill="#11c590" x="12.6" y="3" width="4.8" height="18" rx="2.4"/><rect fill="#7661ff" x="18.4" y="3" width="4.8" height="18" rx="2.4"/>
              </svg>
              <span lang="en">Sorted</span><span lang="ru">По цвету</span>
            </button>
          </div>
        </figcaption>
      </figure>
      <div class="actions">
        <a class="cta" href="\(store)">
          <span lang="en">View in App Store</span><span lang="ru">Открыть в App Store</span>
          <span aria-hidden="true">↗</span>
        </a>
        <a class="cta beta" href="\(beta)">
          <span lang="en">Free beta via TestFlight</span><span lang="ru">Бесплатный бета-тест</span>
          <span aria-hidden="true">↗</span>
        </a>
        <a class="cta" href="media/demo-en.mp4" id="play">
          <svg viewBox="0 0 20 20" fill="currentColor" width="19" height="19" aria-hidden="true"><path d="M3 3.5Q3 .5 5.7 2l11.4 6.5q2.6 1.5 0 3L5.7 18Q3 19.5 3 16.5Z"/></svg>
          <span lang="en">Watch demo</span><span lang="ru">Смотреть демо</span>
          <span class="duration">0:18</span>
        </a>
        <span class="platforms">iPhone, iPad <span lang="en">&amp; Mac</span><span lang="ru">и Mac</span></span>
      </div>
    </section>
    """
  }

  private var tour: HTML {
    """
    <section class="tour" id="how" aria-labelledby="guide">
      <div class="wrap walk">
        <h2 id="guide"><span lang="en">How it works</span><span lang="ru">Как это работает</span></h2>
        <div class="steps">
          <button data-screen="Photo" aria-pressed="true">
            <span class="number">1</span>
            <span lang="en"><strong>Photograph your case</strong>Fit all four corners in the frame. Check the grid and mark any empty slots.</span>
            <span lang="ru"><strong>Снимите коробку сверху</strong>В кадр должны попасть все четыре угла. Проверьте сетку и отметьте пустые ячейки.</span>
          </button>
          <button data-screen="Gradient" aria-pressed="false">
            <span class="number">2</span>
            <span lang="en"><strong>Preview the gradient</strong>See your colors grouped by shade. Tap any marker to find its new spot.</span>
            <span lang="ru"><strong>Посмотрите на градиент</strong>MarkerMap сгруппирует похожие оттенки. Нажмите на маркер, чтобы увидеть его новое место.</span>
          </button>
          <button data-screen="Swap" aria-pressed="false">
            <span class="number">3</span>
            <span lang="en"><strong>Swap one pair at a time</strong>Switch the two highlighted markers and tap Done. Pick up where you left off whenever you like.</span>
            <span lang="ru"><strong>Меняйте маркеры парами</strong>Поменяйте местами два подсвеченных маркера и нажмите «Готово». Можно сделать перерыв и продолжить позже.</span>
          </button>
          <a class="more" href="support/index.html"><span lang="en">Tips for a clear photo</span><span lang="ru">Советы по съёмке</span> <span aria-hidden="true">→</span></a>
        </div>
        <div class="scene">
          <svg viewBox="0 0 500 600" class="sketch" fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round" aria-hidden="true">
            <path d="M54 254C-53 433 434 159 466 260c43 131-498 250-412 83 51-116 411-181 408-95"/>
            <path d="M367 75l12-34m9 53 35-26m-25 50 38-10"/>
          </svg>
          <div class="phone"><img id="screen" src="media/Photo-en.webp" alt="" width="720" height="1564" loading="lazy"></div>
        </div>
      </div>
    </section>
    """
  }

  private var demoDialog: HTML {
    """
    <dialog aria-labelledby="demo-title">
      <span id="demo-title" class="sr"><span lang="en">MarkerMap demo</span><span lang="ru">Демонстрация MarkerMap</span></span>
      <form method="dialog"><button autofocus><span class="sr" lang="en">Close</span><span class="sr" lang="ru">Закрыть</span>
        <svg viewBox="0 0 24 24" width="21" height="21" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" aria-hidden="true"><path d="M5 5l14 14M5 19 19 5"/></svg>
      </button></form>
      <video playsinline controls muted preload="none" aria-describedby="guide"></video>
    </dialog>
    """
  }
}
