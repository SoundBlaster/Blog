import SiteCore

struct Dreams: ProjectSite {
  private let store = "https://apps.apple.com/us/app/dreams-tv/id6826786729"
  private let release = "https://github.com/SoundBlaster/Dreams/releases/latest"

  func pages(in context: ProjectContext) throws -> [Page] {
    let help = try context.documents("support")
    let policy = try context.documents("privacy")
    return [
      page(
        context, title: "Dreams — Digital rain for Apple TV",
        description: "Digital rain and a clock for Apple TV. Set the mood with Dreams."
      ) {
        hero
        atmosphere
        clock
        settings
        mac
      },
      page(
        context, "support/", title: "Support — Dreams",
        description:
          "Learn the Apple TV remote controls for Dreams and find out what to include in a support request."
      ) {
        """
        <section lang="en" data-language="en" data-title="Support — Dreams">
          <h1>Dreams support</h1>
          \(help.en)
        </section>
        <section lang="ru" data-language="ru" data-title="Поддержка — Dreams">
          <h1>Поддержка Dreams</h1>
          \(help.ru)
        </section>
        """
      },
      page(
        context, "privacy/", title: "Privacy — Dreams",
        description:
          "How Dreams for Apple TV renders the rain and clock locally and what data the support website handles."
      ) {
        """
        <section lang="en" data-language="en" data-title="Privacy — Dreams">
          <h1>Privacy policy</h1>
          <p class="updated">Last updated: October 25, 2026.</p>
          \(policy.en)
        </section>
        <section lang="ru" data-language="ru" data-title="Конфиденциальность — Dreams">
          <h1>Политика конфиденциальности</h1>
          <p class="updated">Обновлено 25 октября 2026 года.</p>
          \(policy.ru)
        </section>
        """
      },
    ]
  }

  private func page(
    _ context: ProjectContext, _ path: String = "", title: String, description: String,
    @HTMLBuilder content: () -> HTML
  ) -> Page {
    let home = path.isEmpty
    let mark: HTML =
      home
      ? "<img class=\"brand-mark\" src=\"\(context.icon)\" alt=\"\">"
      : #"<span class="brand-mark">✳</span>"#
    let viewport = "width=device-width, initial-scale=1" + (home ? ", viewport-fit=cover" : "")
    return context.page(
      path, title: title, description: description, viewport: viewport,
      bodyAttributes: home ? #" class="landing""# : #" class="landing information""#
    ) {
      """
      <link rel="stylesheet" href="\(context.href("styles.css"))">
      <link rel="stylesheet" href="\(context.href(home ? "landing.css?v=20261104" : "landing.css"))">
      """
      if !home { "<link rel=\"stylesheet\" href=\"\(context.href("information.css"))\">" }
      "<script src=\"\(context.href("language.js"))\" defer></script>"
      if home { "<script src=\"\(context.href("hero-video.js"))\" defer></script>" }
    } body: {
      """
      <header class="topbar">
        <a class="brand" data-local href="\(context.href())">\(mark) dreams<span class="brand-dot">.</span></a>
        <nav aria-label="Language">
          <a href="?lang=en" data-language-choice="en" lang="en">EN</a><a href="?lang=ru" data-language-choice="ru" lang="ru">RU</a>
        </nav>
      </header>
      <main>\(content())</main>
      <footer>
      """
      if home {
        #"<div class="footer-brand">dreams<span>.</span><small>AN AGENTIC DREAM, FOR EVERY SCREEN.</small></div><div class="footer-links">"#
      } else {
        "<span>© 2026 Egor Merkushev</span>"
      }
      """
      <a data-local href="\(context.href("support/"))">Support / Поддержка</a>
      <a data-local href="\(context.href("privacy/"))">Privacy / Конфиденциальность</a>
      <a href="https://www.apple.com/legal/internet-services/itunes/dev/stdeula/">
      """
      if home {
        #"Apple EULA</a></div><span class="copyright">© 2026 Egor Merkushev</span>"#
      } else {
        """
        <span lang="en" data-language="en">App license (Apple EULA)</span><span lang="ru" data-language="ru">Лицензия приложения (Apple EULA)</span></a>
        """
      }
      "</footer>"
    }
  }

  private var hero: HTML {
    """
    <section class="hero">
      <div class="hero-media" aria-hidden="true">
        <video autoplay muted loop playsinline preload="metadata" poster="assets/rain.jpg"><source src="assets/rain.mp4" type="video/mp4"></video>
      </div>
      <div class="hero-shade">
      </div>
      <div class="hero-copy">
        <div lang="en" data-language="en" data-title="Dreams — Digital rain for Apple TV">
          <p class="kicker"><span class="dot"></span> DREAMS FOR APPLE TV</p>
          <h1>Let it<br><em>rain.</em></h1>
          <p class="hero-text">A little digital rain for your big screen. And a clock, made from the rain itself.</p>
          <div class="hero-action">
            <a class="status" href="\(store)"><span class="dot"></span> View on the App Store</a><a href="#discover">Discover Dreams <span aria-hidden="true">↘</span></a>
          </div>
        </div>
        <div lang="ru" data-language="ru" data-title="Dreams — цифровой дождь для Apple TV">
          <p class="kicker"><span class="dot"></span> DREAMS ДЛЯ APPLE TV</p>
          <h1>Пусть идёт<br><em>дождь.</em></h1>
          <p class="hero-text">Немного цифрового дождя на большом экране. И часы, которые складываются из его капель.</p>
          <div class="hero-action">
            <a class="status" href="\(store)"><span class="dot"></span> Открыть в App Store</a><a href="#discover">Узнать о Dreams <span aria-hidden="true">↘</span></a>
          </div>
        </div>
      </div>
      <button class="hero-play" type="button" hidden><span lang="en" data-language="en">Play background video</span><span lang="ru" data-language="ru">Включить видео на фоне</span></button>
    </section>
    """
  }

  private var atmosphere: HTML {
    """
    <section id="discover" class="intro">
      <div lang="en" data-language="en">
        <p class="section-label">01 / THE ATMOSPHERE</p>
        <h2>A quieter kind<br>of <em>screen time.</em></h2>
        <p>Streams of glowing symbols fall, shift and fade. Leave Dreams on while you work, talk, or settle into a quiet evening.</p>
      </div>
      <div lang="ru" data-language="ru">
        <p class="section-label">01 / АТМОСФЕРА</p>
        <h2>Немного тишины<br>на <em>большом экране.</em></h2>
        <p>Потоки светящихся символов падают, меняются и постепенно растворяются. Оставьте Dreams фоном для работы, разговора или тихого вечера.</p>
      </div>
      <div class="intro-note">
        <span>✳</span>
        <p>DIGITAL RAIN<br>FOR THE ROOM</p>
      </div>
    </section>
    """
  }

  private var clock: HTML {
    """
    <section class="clock-section">
      <div class="clock-image">
        <img src="assets/clock.jpg" alt="" loading="lazy"><span class="image-caption">DREAMS / APPLE TV</span>
      </div>
      <div class="clock-copy">
        <div lang="en" data-language="en">
          <p class="section-label">02 / TIME, REIMAGINED</p>
          <h2>Time flows<br><em>with the rain.</em></h2>
          <p>Turn on the clock and watch the digits emerge from the raindrops. Choose its typeface and size, or let it drift gently across the screen.</p>
        </div>
        <div lang="ru" data-language="ru">
          <p class="section-label">02 / ВРЕМЯ ВНУТРИ ДОЖДЯ</p>
          <h2>Время течёт<br><em>вместе с дождём.</em></h2>
          <p>Включите часы — цифры проступят из капель самого дождя. Выберите шрифт и размер или позвольте часам плавно перемещаться по экрану.</p>
        </div>
      </div>
    </section>
    """
  }

  private var settings: HTML {
    """
    <section class="details">
      <div lang="en" data-language="en">
        <p class="section-label">03 / MAKE IT YOURS</p>
        <h2>Your rain.<br><em>Your rules.</em></h2>
        <p>Give the rain a character of its own. Adjust everything with your Apple TV remote and see the result in the live preview.</p>
        <div class="detail-list">
          <div>
            <span>01</span><strong>Color &amp; glow</strong><small>Set the mood.</small>
          </div>
          <div>
            <span>02</span><strong>Motion &amp; density</strong><small>Find your rhythm.</small>
          </div>
          <div>
            <span>03</span><strong>Clock &amp; typeface</strong><small>Make time yours.</small>
          </div>
        </div>
        <p class="fine-print">Requires tvOS 18 or later. Dreams runs while open and does not replace the Apple TV system screensaver.</p>
      </div>
      <div lang="ru" data-language="ru">
        <p class="section-label">03 / НАСТРОЙТЕ ПОД СЕБЯ</p>
        <h2>Ваш дождь.<br><em>Ваши правила.</em></h2>
        <p>У дождя может быть свой характер. Меняйте настройки с пульта Apple TV и сразу смотрите на результат.</p>
        <div class="detail-list">
          <div>
            <span>01</span><strong>Цвет и свечение</strong><small>Создайте настроение.</small>
          </div>
          <div>
            <span>02</span><strong>Движение и плотность</strong><small>Найдите свой ритм.</small>
          </div>
          <div>
            <span>03</span><strong>Часы и шрифт</strong><small>Добавьте время.</small>
          </div>
        </div>
        <p class="fine-print">Требуется tvOS 18 или новее. Dreams работает, пока открыт, и не заменяет системную заставку Apple TV.</p>
      </div>
    </section>
    """
  }

  private var mac: HTML {
    """
    <section class="mac-section" id="mac">
      <div class="mac-heading">
        <div lang="en" data-language="en">
          <p class="section-label">04 / DREAMS FOR MAC</p>
          <h2>When agents work,<br><em>the rain responds.</em></h2>
          <p>Dreams turns your agents’ activity into digital rain. Messages make it surge; tool calls appear as lines across your screen. Connect Codex or Claude Code and see when your agents are at work, at a glance.</p>
          <a class="mac-link" href="\(release)">Download for Mac <span aria-hidden="true">↗</span></a>
          <p class="mac-caption">AGENTIC SCREENSAVER FOR YOUR MAC</p>
        </div>
        <div lang="ru" data-language="ru">
          <p class="section-label">04 / DREAMS ДЛЯ MAC</p>
          <h2>Агенты работают.<br><em>Дождь оживает.</em></h2>
          <p>Dreams превращает работу агентов в цифровой дождь. Сообщения усиливают его, а вызовы инструментов появляются строками на экране. Подключите Codex или Claude Code, чтобы с одного взгляда видеть, когда агенты заняты.</p>
          <a class="mac-link" href="\(release)">Скачать для Mac <span aria-hidden="true">↗</span></a>
          <p class="mac-caption">AGENTIC SCREENSAVER ДЛЯ ВАШЕГО MAC</p>
        </div>
      </div>
      <div class="mac-window">
        <div lang="en" data-language="en">
          <img src="assets/mac-settings.jpg" alt="Dreams for Mac settings window with rain controls and a live preview" loading="lazy">
        </div>
        <div lang="ru" data-language="ru">
          <img src="assets/mac-settings.jpg" alt="Окно настроек Dreams для Mac с параметрами дождя и живым превью" loading="lazy">
        </div>
      </div>
    </section>
    """
  }
}
