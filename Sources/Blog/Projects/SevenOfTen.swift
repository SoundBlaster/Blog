import SiteCore

struct SevenOfTen: ProjectSite {
  private let store = "https://apps.apple.com/ru/app/7-of-10/id6819879067"

  func pages(in context: ProjectContext) throws -> [Page] {
    try [
      landing(context), information(context, privacy: false), information(context, privacy: true),
    ]
  }

  private func landing(_ context: ProjectContext) throws -> Page {
    // Publication rebases the existing rich preview, including its language alternates.
    let url = Publication.domain + context.project.route
    guard let app = context.project.application else {
      throw SiteError("Missing 7 of 10 app metadata")
    }
    let schema = try Publication.jsonLD(
      [
        "@context": "https://schema.org", "@type": "SoftwareApplication",
        "name": context.project.name, "alternateName": "7 of 10",
        "applicationCategory": app.category, "operatingSystem": app.platform,
        "description":
          "Сжимайте фотографии на iPhone и iPad: настройте размер, сравните детали и сохраните JPEG-копию. Всё на вашем устройстве.",
        "url": url, "image": url + "assets/og-image.jpg",
        "author": ["@type": "Person", "name": "Egor Merkushev"],
        "inLanguage": ["ru", "en"], "installUrl": store,
      ] as [String: Any])
    return context.page(
      title: "7 из 10 — меньше вес, больше свободы",
      description:
        "7 из 10 — сжимайте фотографии на iPhone и iPad. Настройте размер, сравните детали и сохраните JPEG-копию. Всё на вашем устройстве.",
      language: "ru"
    ) {
      """
      <meta name="theme-color" content="#f8f7f2">
      <link rel="alternate" hreflang="ru" href="\(url)">
      <link rel="alternate" hreflang="en" href="\(url)?lang=en">
      <link rel="alternate" hreflang="x-default" href="\(url)">
      <meta property="og:type" content="website">
      <meta property="og:site_name" content="7 из 10 · 7 of 10">
      <meta property="og:url" content="\(url)">
      <meta property="og:title" content="7 из 10 — фотокомпрессор · 7 of 10 — photo compressor">
      <meta property="og:description" content="Сжимайте фото на iPhone и iPad прямо на устройстве. Compress photos on iPhone and iPad, right on your device.">
      <meta property="og:image" content="\(url)assets/og-image.jpg">
      <meta property="og:image:width" content="1200">
      <meta property="og:image:height" content="630">
      <meta property="og:image:alt" content="7 of 10: original vs compressed portrait, −89% file size">
      <meta property="og:locale" content="ru_RU">
      <meta property="og:locale:alternate" content="en_US">
      <meta name="twitter:card" content="summary_large_image">
      <link rel="icon" type="image/svg+xml" href="assets/favicon.svg?v=2">
      <link rel="apple-touch-icon" href="\(context.icon)?v=2">
      <link rel="preload" as="image" href="assets/mona-lisa.jpg" fetchpriority="high">
      <link rel="preload" as="font" type="font/woff2" href="assets/fonts/gatchina-regular.woff2" crossorigin>
      <link rel="preload" as="font" type="font/woff2" href="assets/fonts/gatchina-italic.woff2" crossorigin>
      <link rel="stylesheet" href="landing.css?v=6">
      <script>
        // Pick the language before first paint so English visitors don't see Russian copy flash.
        (() => {
          let lang = new URLSearchParams(location.search).get('lang');
          if (lang !== 'ru' && lang !== 'en') {
            try { lang = localStorage.getItem('7of10-lang'); } catch (error) { lang = null; }
          }
          if (lang !== 'ru' && lang !== 'en') lang = /^ru|^be|^uk|^kk/i.test(navigator.language || '') ? 'ru' : 'en';
          document.documentElement.lang = lang;
          document.documentElement.classList.add('js');
          if (lang === 'en') document.documentElement.classList.add('lang-pending');
        })();
      </script>
      <script src="landing.js" defer></script>
      """
      schema
    } body: {
      navigation
      #"<main id="main">"#
      hero
      benefits
      controls
      details
      workflow
      privacy
      faq
      closing
      "</main>"
      footer
    }
  }

  private func label(_ ru: String, _ en: String) -> HTML {
    "<span data-ru=\"\(ru)\" data-en=\"\(en)\">\(ru)</span>"
  }

  private func credit(language: String) -> HTML {
    let ru = "Шрифт Gatchina — Дмитрий Антонов / Синяя Кривая,"
    let en = "Gatchina typeface by Dimitri Antonov / Blue Curve Designstudio,"
    return """
      <p class="font-credit"><span data-ru="\(ru)" data-en="\(en)">\(language == "ru" ? ru : en)</span> <a href="https://creativecommons.org/licenses/by/4.0/" rel="license noopener">CC BY 4.0</a></p>
      """
  }

  private func information(_ context: ProjectContext, privacy: Bool) throws -> Page {
    let name = privacy ? "privacy" : "support"
    let text = try context.documents(name)
    let other = privacy ? "Support" : "Privacy"
    let otherLink = privacy ? "../support/" : "../privacy/"
    let email: HTML =
      #"<p class="support-email"><a href="mailto:Egor.Merkushev@yandex.ru">Egor.Merkushev@yandex.ru</a></p>"#
    // Both language scripts match relative href prefixes and keep #ru and #en links working.
    return context.page(
      name + "/", title: "\(privacy ? "Privacy" : "Support") — 7 of 10",
      description: "\(privacy ? "Privacy policy" : "Support") for 7 of 10 photo compression app."
    ) {
      """
      <meta name="theme-color" content="#f8f7f2">
      <link rel="icon" type="image/svg+xml" href="../assets/favicon.svg?v=2">
      <link rel="stylesheet" href="../styles.css?v=3">
      <link rel="preload" as="font" type="font/woff2" href="../assets/fonts/gatchina-regular.woff2" crossorigin>
      <link rel="preload" as="font" type="font/woff2" href="../assets/fonts/gatchina-italic.woff2" crossorigin>
      <script src="../legal-language.js?v=2" defer></script>
      """
    } body: {
      """
      <header class="topbar">
        <a class="brand" href="../" aria-label="7 of 10"><img class="brand-mark" src="../assets/favicon.svg?v=2" width="36" height="36" alt="7 of 10"><span class="wordmark" aria-hidden="true">7/10</span></a>
        <nav class="language" aria-label="Language"><a href="#ru" lang="ru">RU</a><a href="#en" lang="en" aria-current="true">EN</a></nav>
      </header>
      """
      if privacy {
        """
        <main class="legal-page">
          <p class="eyebrow">7 OF 10 · PRIVACY</p>
          <h1 data-ru="Политика конфиденциальности" data-en="Privacy policy">Privacy policy</h1>
          <p class="updated" data-ru="Дата вступления в силу: 7 октября 2026 года." data-en="Effective date: October 7, 2026">Effective date: October 7, 2026</p>
          <article id="en" lang="en">\(text.en)</article>
          <article id="ru" lang="ru">\(text.ru)</article>
        """
      } else {
        """
        <main class="legal-page support-page">
          <p class="eyebrow">7 OF 10 · SUPPORT</p>
          <h1 data-ru="Чем можем помочь?" data-en="How can we help?">How can we help?</h1>
          <article id="en" lang="en">
            <p>For help with photo compression, exports, metadata, or your Pro purchase, email:</p>
            \(email)
            \(text.en)
          </article>
          <article id="ru" lang="ru">
            <h2>Поддержка</h2>
            <p>Если нужна помощь со сжатием, экспортом, метаданными или покупкой Pro, напишите:</p>
            \(email)
            \(text.ru)
          </article>
        """
      }
      """
        <p class="legal-back"><a href="../">← 7 of 10</a> <a href="\(otherLink)">\(other) / \(privacy ? "Поддержка" : "Конфиденциальность") →</a></p>
      </main>
      <footer>
        <span>© 2026 Egor Merkushev</span>
        <a href="\(otherLink)">\(other)</a>
        <span class="footer-note wordmark" role="img" aria-label="7 of 10"><span aria-hidden="true">7/10</span></span>
        \(credit(language: "en"))
      </footer>
      """
    }
  }

  private var navigation: HTML {
    """
    <a class="skip-link" href="#main" data-ru="К содержимому" data-en="Skip to content">К содержимому</a>
    <header class="header wrap">
      <a class="brand" href="#top" aria-label="7 of 10"><img class="brand-icon" src="assets/favicon.svg?v=2" width="39" height="39" alt="7 of 10"><span class="wordmark" aria-hidden="true">7/10</span></a>
      <nav class="nav" aria-label="Навигация" data-label-ru="Навигация" data-label-en="Navigation">
        <a href="#features" data-ru="Возможности" data-en="Features">Возможности</a>
        <a href="#faq" data-ru="Вопросы" data-en="FAQ">Вопросы</a>
        <a href="support/" data-ru="Поддержка" data-en="Support">Поддержка</a>
      </nav>
      <div class="language" role="group" aria-label="Язык" data-label-ru="Язык" data-label-en="Language">
        <button type="button" data-language="ru" aria-pressed="true">RU</button><span>/</span><button type="button" data-language="en" aria-pressed="false">EN</button>
      </div>
    </header>
    """
  }

  private var hero: HTML {
    """
    <section class="hero wrap" id="top">
      <div class="hero-copy">
        <p class="eyebrow"><span class="tiny-dot"></span>\(label("ФОТОКОМПРЕССОР ДЛЯ iPHONE И iPAD", "PHOTO COMPRESSION FOR iPHONE & iPAD"))</p>
        <h1>\(label("Меньше вес", "Less weight"))<br><em data-ru="Больше" data-en="More">Больше</em><br><em data-ru="свободы" data-en="possibilities">свободы</em></h1>
        <p class="hero-description" data-ru="Любимые фотографии. Только легче. Выбирайте размер, проверяйте детали и сохраняйте результат — всё на вашем устройстве." data-en="The photos you love. A little lighter. Choose a size, check the details, and save the result — all on your device.">Любимые фотографии. Только легче. Выбирайте размер, проверяйте детали и сохраняйте результат — всё на вашем устройстве.</p>
        <div class="hero-actions">
          <a class="button button-dark" href="\(store)">\(label("Загрузить в App Store", "Download on the App Store"))<span aria-hidden="true">↗</span></a><a class="text-link" href="#features">\(label("Как это работает", "See how it works"))<span aria-hidden="true">↘</span></a><a class="availability" href="\(store)"><span class="tiny-dot pulse" aria-hidden="true"></span>\(label("Уже доступно · iPhone и iPad", "Now on the App Store · iPhone & iPad"))</a>
        </div>
        <p class="hero-footnote"><svg viewBox="0 0 20 20" fill="none" aria-hidden="true"><rect x="5" y="8" width="10" height="8" rx="2"/><path d="M7 8V5a3 3 0 0 1 6 0v3"/></svg>\(label("Ваши фото остаются вашими.", "Your photos stay yours."))</p>
      </div>
      <div class="hero-demo" id="demo">
        <div class="demo-heading">
          \(label("ИСКУССТВО УМЕНЬШАТЬ", "THE ART OF MAKING LESS"))<span id="preset-counter" aria-hidden="true">02 / 03</span>
        </div>
        <div class="comparison" id="comparison" style="--split:50%">
          <img class="demo-original" id="demo-original" src="assets/mona-lisa.jpg" width="1254" height="1254" alt="Портрет Моны Лизы — оригинал для сравнения" data-alt-ru="Портрет Моны Лизы — оригинал для сравнения" data-alt-en="Mona Lisa portrait — original for comparison" fetchpriority="high">
          <img class="demo-compressed" id="demo-compressed" width="1254" height="1254" alt="" hidden>
          <div class="image-label image-label-original">
            \(label("Оригинал", "Original"))<strong id="original-size">JPEG</strong>
          </div>
          <div class="image-label image-label-result" hidden>
            \(label("Результат", "Compressed"))<strong id="compressed-size">—</strong>
          </div>
          <div class="comparison-divider" hidden>
            <span aria-hidden="true"><img src="assets/favicon.svg?v=2" width="45" height="45" alt=""></span>
          </div>
          <input id="comparison-range" type="range" min="0" max="100" value="50" aria-label="Положение разделителя сравнения" data-label-ru="Положение разделителя сравнения" data-label-en="Before and after comparison position" hidden>
          <div class="saving" hidden>
            <span class="saving-arrow" aria-hidden="true">↘</span><strong id="saving-percent">—</strong>\(label("к размеру файла", "file size"))
          </div>
        </div>
        <div class="demo-controls" hidden>
          <div class="presets" role="group" aria-label="Степень сжатия" data-label-ru="Степень сжатия" data-label-en="Compression level">
            <button type="button" data-preset="gentle" aria-pressed="false" data-ru="Бережно" data-en="Gentle">Бережно</button><button type="button" data-preset="balanced" aria-pressed="true" data-ru="Баланс" data-en="Balanced">Баланс</button><button type="button" data-preset="small" aria-pressed="false" data-ru="Минимум" data-en="Smallest">Минимум</button>
          </div>
          <span class="demo-hint" data-ru="Потяните разделитель ↔" data-en="Drag to compare ↔">Потяните разделитель ↔</span>
        </div>
        <p class="demo-note" id="demo-note" aria-live="polite" data-ru="Одна фотография. Много возможностей." data-en="One photo. Many possibilities.">Одна фотография. Много возможностей.</p>
        <noscript>
        <p class="demo-note">Для интерактивного сравнения включите JavaScript. / Enable JavaScript to compare images.</p>
        </noscript>
      </div>
    </section>
    """
  }

  private var benefits: HTML {
    """
    <div class="benefit-strip wrap">
      <span><i aria-hidden="true">↔</i>\(label("Сравнивайте до сохранения", "Compare before you save"))</span><span><i aria-hidden="true">◎</i>\(label("Управляйте качеством", "You choose the quality"))</span><span><i aria-hidden="true">↗</i>\(label("Сохраняйте отдельную копию", "Keep your original intact"))</span>
    </div>
    """
  }

  private var controls: HTML {
    """
    <section class="control-section wrap section" id="features">
      <div class="section-intro reveal">
        <p class="eyebrow" data-ru="01 — ВАШ ИДЕАЛЬНЫЙ БАЛАНС" data-en="01 — FIND YOUR BALANCE">01 — ВАШ ИДЕАЛЬНЫЙ БАЛАНС</p>
        <h2>\(label("Хорошее фото", "A great photo"))<br><em data-ru="Разумный размер" data-en="A sensible size">Разумный размер</em></h2>
        <p data-ru="Для письма, анкеты или просто свободного места. Три настройки, чтобы фотография подошла под вашу задачу." data-en="For an email, an upload, or a little more room. Three controls to make a photo fit your needs.">Для письма, анкеты или просто свободного места. Три настройки, чтобы фотография подошла под вашу задачу.</p>
      </div>
      <div class="controls-layout">
        <div class="app-stage reveal">
          <span class="stage-word" aria-hidden="true">less is<br><em>more.</em></span><img src="assets/compression-screen.jpg" width="589" height="1280" loading="lazy" alt="Экран приложения с настройками размера, веса и качества JPEG" data-alt-ru="Экран приложения с настройками размера, веса и качества JPEG" data-alt-en="App screen showing dimensions, target file size, and JPEG quality controls"><span class="stage-caption" data-ru="РЕАЛЬНЫЙ ЭКРАН. ПОЛНЫЙ КОНТРОЛЬ." data-en="REAL APP. FULL CONTROL.">РЕАЛЬНЫЙ ЭКРАН. ПОЛНЫЙ КОНТРОЛЬ.</span>
        </div>
        <div class="control-list reveal">
          <article>
            <span class="control-number">01</span>
            <div>
              <h3 data-ru="Пиксели по делу" data-en="Just enough pixels">Пиксели по делу</h3>
              <p data-ru="Задайте максимальную сторону изображения. Меньше разрешение — меньше файл." data-en="Set the longest edge of your image. Smaller dimensions make a smaller file.">Задайте максимальную сторону изображения. Меньше разрешение — меньше файл.</p>
              <span class="control-example">640 <span>·</span> 1080 <span>·</span> 2048 px</span>
            </div>
          </article>
          <article>
            <span class="control-number">02</span>
            <div>
              <h3 data-ru="Вес под задачу" data-en="A size that fits">Вес под задачу</h3>
              <p data-ru="Укажите желаемый размер файла. Приложение подберёт сжатие, чтобы приблизиться к цели." data-en="Choose a target file size. The app adjusts compression to get close to it.">Укажите желаемый размер файла. Приложение подберёт сжатие, чтобы приблизиться к цели.</p>
              <span class="control-example">500 kB <span>·</span> 1 MB <span>·</span> 2 MB</span>
            </div>
          </article>
          <article>
            <span class="control-number">03</span>
            <div>
              <h3 data-ru="Качество на ваш вкус" data-en="Quality, your call">Качество на ваш вкус</h3>
              <p data-ru="Настройте качество JPEG и сразу оцените результат. Последнее слово всегда за вами." data-en="Adjust JPEG quality and see the result. You always have the final say.">Настройте качество JPEG и сразу оцените результат. Последнее слово всегда за вами.</p>
              <div class="quality-line" aria-hidden="true">
                <span></span><i></i>
              </div>
              <div class="quality-labels">
                \(label("Меньше файл", "Smaller file"))\(label("Больше деталей", "More detail"))
              </div>
            </div>
          </article>
        </div>
      </div>
    </section>
    """
  }

  private var details: HTML {
    """
    <section class="detail-section">
      <div class="wrap detail-layout">
        <div class="detail-copy reveal">
          <p class="eyebrow" data-ru="02 — ПРИСМОТРИТЕСЬ" data-en="02 — LOOK CLOSER">02 — ПРИСМОТРИТЕСЬ</p>
          <h2>\(label("Всё дело", "It's all in"))<br><em data-ru="в деталях" data-en="the details">в деталях</em></h2>
          <p data-ru="Проведите границу между оригиналом и сжатой копией. Откройте сравнение на весь экран и рассмотрите нужный фрагмент под лупой." data-en="Slide between the original and the compressed copy. Open the comparison full screen and use the magnifier to inspect a detail.">Проведите границу между оригиналом и сжатой копией. Откройте сравнение на весь экран и рассмотрите нужный фрагмент под лупой.</p>
          <span class="detail-note" data-ru="Меньше догадок. Больше уверенности." data-en="Less guesswork. More confidence.">Меньше догадок. Больше уверенности.</span>
        </div>
        <figure class="detail-figure reveal">
          <div class="detail-crop">
            <img src="assets/detail-screen.jpg" width="589" height="1280" loading="lazy" alt="Полноэкранное сравнение в приложении с лупой на глазе портрета" data-alt-ru="Полноэкранное сравнение в приложении с лупой на глазе портрета" data-alt-en="In-app comparison with a magnifier over the portrait's eye">
          </div>
          <figcaption data-ru="Лупа в приложении · пример сильного сжатия" data-en="In-app magnifier · heavy compression example">
            Лупа в приложении · пример сильного сжатия
          </figcaption>
        </figure>
      </div>
    </section>
    """
  }

  private var workflow: HTML {
    """
    <section class="workflow-section wrap section">
      <div class="section-intro reveal">
        <p class="eyebrow" data-ru="03 — В ВАШЕМ РИТМЕ" data-en="03 — FITS YOUR FLOW">03 — В ВАШЕМ РИТМЕ</p>
        <h2>\(label("Меньше действий", "Fewer steps"))<br><em data-ru="Больше пользы" data-en="More possibilities">Больше пользы</em></h2>
      </div>
      <div class="feature-pair">
        <article class="shortcut-card reveal">
          <div>
            <span class="feature-symbol" aria-hidden="true">⌘</span>
            <h3 data-ru="Встроится в привычки" data-en="Part of your routine">Встроится в привычки</h3>
            <p data-ru="Сжимайте фото из меню «Поделиться» или добавьте действие в Shortcuts. Один снимок за запуск, без лишних переходов." data-en="Compress from the share sheet or add an action to Shortcuts. One image per run, with fewer app switches.">Сжимайте фото из меню «Поделиться» или добавьте действие в Shortcuts. Один снимок за запуск, без лишних переходов.</p>
          </div>
          <div class="shortcut-image">
            <img src="assets/shortcuts-screen.jpg" width="589" height="1280" loading="lazy" alt="Действие Compress Image в Apple Shortcuts" data-alt-ru="Действие Compress Image в Apple Shortcuts" data-alt-en="Compress Image action in Apple Shortcuts">
          </div>
        </article>
        <article class="metadata-card reveal">
          <div>
            <span class="feature-symbol" aria-hidden="true">ⓘ</span>
            <h3 data-ru="Не только изображение" data-en="More than a picture">Не только изображение</h3>
            <p data-ru="Посмотрите данные камеры, дату и координаты съёмки. Решайте, чем делиться вместе с фотографией." data-en="Inspect camera details, the date, and the photo's location. Decide what to share along with the image.">Посмотрите данные камеры, дату и координаты съёмки. Решайте, чем делиться вместе с фотографией.</p>
          </div>
          <div class="metadata-illustration" aria-hidden="true">
            <div>
              <span>EXIF</span><span>↗</span>
            </div>
            <p>\(label("Камера", "Camera"))<span>Apple iPhone</span></p>
            <p>\(label("Дата съёмки", "Date taken"))<span>2026:10:07</span></p>
            <p>\(label("Геопозиция", "Location"))<span>GPS</span></p>
            <div class="metadata-remove">
              \(label("Удаление метаданных", "Remove metadata"))<strong>PRO</strong>
            </div>
          </div>
          <p class="pro-note" data-ru="Pro — разовая покупка для удаления метаданных." data-en="Pro is a one-time purchase for metadata removal.">Pro — разовая покупка для удаления метаданных.</p>
        </article>
      </div>
    </section>
    """
  }

  private var privacy: HTML {
    """
    <section class="privacy-section wrap reveal" id="privacy">
      <svg class="privacy-lock" viewBox="0 0 48 56" fill="none" aria-hidden="true"><rect x="6" y="24" width="36" height="28" rx="8"/><path d="M14 24V15a10 10 0 0 1 20 0v9M24 35v7"/></svg>
      <p class="eyebrow" data-ru="ЛИЧНОЕ ОСТАЁТСЯ ЛИЧНЫМ" data-en="PERSONAL STAYS PERSONAL">ЛИЧНОЕ ОСТАЁТСЯ ЛИЧНЫМ</p>
      <h2>\(label("Ваши фотографии", "Your photos"))<br><em data-ru="Только у вас" data-en="Only with you">Только у вас</em></h2>
      <p data-ru="Сжатие происходит на устройстве. Фотографии не отправляются на серверы разработчика. Оригинал остаётся на месте — вы сохраняете новую JPEG-копию." data-en="Compression happens on your device. Photos are never uploaded to the developer's servers. Your original stays intact — you save a new JPEG copy.">Сжатие происходит на устройстве. Фотографии не отправляются на серверы разработчика. Оригинал остаётся на месте — вы сохраняете новую JPEG-копию.</p>
      <a class="text-link" href="privacy/">\(label("О конфиденциальности", "Read our privacy policy"))<span aria-hidden="true">↗</span></a>
    </section>
    """
  }

  private var faq: HTML {
    """
    <section class="faq-section wrap" id="faq">
      <h2 data-ru="Кстати, о главном" data-en="A few good questions">Кстати, о главном</h2>
      <div>
        <details>
          <summary data-ru="Качество фотографии изменится?" data-en="Will image quality change?">Качество фотографии изменится?</summary>
          <p data-ru="JPEG использует сжатие с потерями. Чем меньше размер и ниже качество, тем заметнее изменения. Сравнение и лупа помогают выбрать подходящий баланс перед сохранением." data-en="JPEG uses lossy compression. Lower dimensions and quality can make changes more visible. The comparison and magnifier help you choose a balance before saving.">JPEG использует сжатие с потерями. Чем меньше размер и ниже качество, тем заметнее изменения. Сравнение и лупа помогают выбрать подходящий баланс перед сохранением.</p>
        </details>
        <details>
          <summary data-ru="Размер файла будет точно таким, как я задам?" data-en="Will the file match my target size exactly?">Размер файла будет точно таким, как я задам?</summary>
          <p data-ru="Целевой размер приблизительный. Результат зависит от содержимого фотографии, разрешения и выбранного качества JPEG. Фактический размер можно проверить до сохранения." data-en="The target is approximate. The result depends on the photo's content, dimensions, and JPEG quality. You can check the actual size before saving.">Целевой размер приблизительный. Результат зависит от содержимого фотографии, разрешения и выбранного качества JPEG. Фактический размер можно проверить до сохранения.</p>
        </details>
        <details>
          <summary data-ru="Для чего нужна покупка Pro?" data-en="What does Pro unlock?">Для чего нужна покупка Pro?</summary>
          <p data-ru="Сжатие, сравнение и сохранение доступны без Pro. Разовая покупка открывает удаление метаданных, в том числе через действие Shortcuts." data-en="Compression, comparison, and saving work without Pro. A one-time purchase unlocks metadata removal, including through the Shortcuts action.">Сжатие, сравнение и сохранение доступны без Pro. Разовая покупка открывает удаление метаданных, в том числе через действие Shortcuts.</p>
        </details>
      </div>
    </section>
    """
  }

  private var closing: HTML {
    """
    <section class="closing wrap reveal">
      <img class="brand-icon" src="assets/favicon.svg?v=2" width="39" height="39" alt="" aria-hidden="true">
      <p class="closing-wordmark" aria-label="7 of 10"><span class="wordmark" aria-hidden="true">7/10</span></p>
      <h2>\(label("Оставьте главное", "Keep what matters"))<br><em data-ru="Уменьшите остальное" data-en="Make the rest lighter">Уменьшите остальное</em></h2>
      <a class="store-link" href="\(store)"><span class="tiny-dot"></span>\(label("Уже доступно в App Store", "Now on the App Store"))</a><span class="platforms">iPhone & iPad</span>
      <div class="closing-actions">
        <a class="button button-dark" href="\(store)">\(label("Загрузить в App Store", "Download on the App Store"))<span aria-hidden="true">↗</span></a><a class="text-link" href="#demo">\(label("Попробовать сравнение", "Try the comparison"))<span aria-hidden="true">↑</span></a><a class="text-link" href="support/">\(label("Задать вопрос", "Ask a question"))<span aria-hidden="true">↗</span></a>
      </div>
    </section>
    """
  }

  private var footer: HTML {
    """
    <footer class="footer wrap">
      <a class="brand" href="#top" aria-label="7 of 10"><span class="wordmark" aria-hidden="true">7/10</span></a><span>© 2026 Egor Merkushev</span>
      <div>
        <a href="privacy/" data-ru="Конфиденциальность" data-en="Privacy">Конфиденциальность</a><a href="support/" data-ru="Поддержка" data-en="Support">Поддержка</a><a href="#top" aria-label="Наверх" data-label-ru="Наверх" data-label-en="Back to top">↑</a>
      </div>
      \(credit(language: "ru"))
    </footer>
    """
  }
}
