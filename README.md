# Блог Егора Меркушева

Swift собирает Markdown, авторские страницы и ресурсы в статический сайт. В Docker работает только Nginx для просмотра. Для публикации достаточно хостинга с поддержкой HTML и `index.html` в каталогах.

[На REG.RU](https://egormerkushev.ru/new-blog/) · [Локальный preview с черновиками](http://127.0.0.1:8788/new-blog/) · [Локальная версия для публикации](http://127.0.0.1:8789/new-blog/) · [Локальный WordPress](Documentation/WordPress.md)

## Как редактировать

На рабочем Mac подключите TB5, запустите Docker Desktop и выполните в корне репозитория одну из команд.

```sh
./blog serve    # Собрать обе версии и запустить Nginx в фоне
./blog watch    # То же, с пересборкой и обновлением открытой страницы
./blog stop     # Остановить локальный Nginx
```

В режиме `watch` изменения обновляют только preview на порту 8788. Для обновления версии на 8789 выполните `./blog build`. После `Ctrl+C` Nginx продолжит работать. Перед отключением TB5 остановите обе локальные копии, если они запущены. Для WordPress выполните `docker compose down`.

Новый текст создаётся в папке `Content/Articles/`. В отдельном окне терминала выполните команду

```sh
./blog new "О работе над блогом" --slug making-of
```

Откройте `Content/Articles/making-of/article.md`. Метаданные записываются по одному полю на строку. Обязательны `title`, `date` и `path`. Синтаксис простой, без кавычек и вложенных объектов YAML.

```markdown
---
title: О работе над блогом
date: 2026-12-27
path: /making-of/
topic: Разработка
summary: Как устроена сборка сайта на Swift.
draft: true
---

Первая запись со ссылкой на [архив](/archive/).

## С чего всё началось

Текст раздела.
```

- Путь пишется без `/new-blog`. Для Markdown-ссылок с начальным `/` префикс добавляется при сборке. Соседний файл можно указать как `![Схема](diagram.svg)`.
- Положите рядом `cover.webp` и укажите `cover: cover.webp` для обложки. Файлы `style.css` и `page.js` автоматически подключаются только на этой странице.
- Снимите `draft: true`, когда текст и ресурсы готовы войти в сборку. Черновик в `Content` может попасть в Git. Для приватных материалов используйте игнорируемую папку `Preview/` с явным подключением из Swift.
- Укажите `kind: page`, если страница должна попасть в раздел проектов вместо хронологического архива.

## Где менять дизайн

1. У обычной [статьи](Content/Articles/wp-451/article.md) есть общий макет в [Pages.swift](Sources/Blog/Pages.swift). Основные стили лежат в [blog.css](Public/assets/blog.css).
2. Для уникальной композиции напишите функцию, которая возвращает `Page`, и подключите её в [Site.swift](Sources/Blog/Site.swift). [SolarEssay.swift](Sources/Blog/SolarEssay.swift) собирает оглавление из заголовков Markdown и добавляет интерактивный пример после пятого раздела. Обложка, аннотация, CSS и JavaScript этого примера хранятся локально рядом с рукописью в `Preview/solar-democracy/`.
3. Самостоятельный лендинг можно положить целиком в `Public/<имя>/` с относительными ссылками, как [MarkerMap](Public/markermap/index.html). Чтобы появиться в каталоге и поиске, добавьте проект в `Project.all`.

Минимальная авторская страница внутри `Blog.makeSite()` может выглядеть так

```swift
let title = "Моя мастерская"
try site.add(Page("/studio/") {
  layout.document(title, active: "") {
    "<h1>\(title)</h1>"
    "<a href=\"\(base("/archive/"))\">Архив</a>"
  }
})
```

Функция `layout.document` даёт шапку, тему и поиск. Можно вернуть собственный HTML-документ целиком. В `HTML` интерполяция строк экранирует разметку. Используйте `HTML(raw:)` только для доверенного HTML. За преобразование Markdown, URL, проверку ссылок и запись файлов отвечает [SiteCore](Sources/SiteCore).

## Проверки и результат

```sh
./blog test
./blog check                  # Публичные материалы, без записи файлов сайта
./blog check --preview        # Включая черновики и локальное эссе
./blog check --base-path /    # Проверить те же маршруты для корня домена
./blog build --preview        # Пересобрать локальный просмотр
./blog build                  # Подготовить статические файлы для /new-blog/
./blog package                # Собрать release и упаковать его для ISPmanager
```

Сборка проверяет совпадения путей, локальные ссылки в HTML и CSS, в том числе якоря. При ошибке в контенте продолжает работать предыдущая сборка. Доступность внешних ссылок не проверяется.

| Каталог внутри `BLOG_BUILD_ROOT` | Назначение |
| --- | --- |
| `preview/public/new-blog/` | Локальный просмотр. Содержит черновики и, при наличии, [эссе](http://127.0.0.1:8788/new-blog/solar-democracy/) из `Preview/solar-democracy/article.md`. |
| `release/public/new-blog/` | Файлы для REG.RU. Черновики, приватное эссе и его ресурсы исключены. На главной выбран материал о 0AL. |

## Публикация в подкаталоге

`./blog package` печатает путь к архиву `release/new-blog.tar.gz`. Команда выполняется локально. Имена в архиве нормализованы в Unicode NFC, чтобы кириллические пути с macOS совпадали со ссылками на Linux.

Архив начинается сразу с содержимого сайта. В ISPmanager загружайте и распаковывайте его **только в `/www/egormerkushev.ru/new-blog/`**. Перед обновлением проверьте выбранный каталог и список заменяемых файлов. После распаковки уберите загруженный архив и проверьте [главную](https://egormerkushev.ru/new-blog/), [архив статей](https://egormerkushev.ru/new-blog/archive/) и главную WordPress.

На время параллельной работы с WordPress в общем шаблоне установлен `noindex,nofollow`. У старых лендингов сохранены исходные canonical URL. Перед переездом в корень домена проверьте индексацию и старые ссылки отдельно.

## Инструменты

Swift tools 6.2+, проверено на macOS со Swift 6.4. На рабочем Mac [Tools/paths.sh](Tools/paths.sh) использует локальный helper `tb5-build-cache` для проверки тома и размещения сборок. Для других машин с установленным Swift достаточно SwiftPM и отдельной папки вывода.

```sh
export BLOG_BUILD_ROOT="$PWD/.build/blog-output"
swift run blog build
swift test
```

Воспроизводимая сборка сайта из Git обходится без WordPress, Python-пакетов для миграции и приватной рукописи. [Импорт и проверка переноса](Documentation/WordPress.md) нужны только для сравнения с архивом.

Зависимости сборки закреплены в [Package.resolved](Package.resolved). Лицензии [swift-markdown](https://github.com/swiftlang/swift-markdown/blob/0.9.0/LICENSE.txt), [swift-argument-parser](https://github.com/apple/swift-argument-parser/blob/1.8.2/LICENSE.txt) и [swift-cmark](https://github.com/swiftlang/swift-cmark/blob/0.9.0/COPYING) находятся в исходных проектах. Файлы шрифтов [Onest](Public/assets/fonts/onest-OFL.txt) и [Source Serif 4](Public/assets/fonts/source-serif-4-OFL.txt) поставляются локально с SIL OFL 1.1. У существующих лендингов сохранены собственные сведения об авторстве и лицензиях.
