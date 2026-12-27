"""One-time, read-only import from the local public REST API and its file snapshot."""
from pathlib import Path
from urllib.parse import unquote, urlsplit
from urllib.request import urlopen
from bs4 import BeautifulSoup
from markdownify import markdownify
import html
import json
import re
import shutil
import sys

origin = "http://127.0.0.1:8787"
uploads = "/wp-content/uploads/"
site, target = (Path(arg).resolve() for arg in sys.argv[1:])
target.mkdir(parents=True, exist_ok=False)  # never overwrite edited articles
public = target / "Public"
articles = target / "Content/Articles"
issues = []
categories = {
    'macOS': [475,392,330,241,219,157,77], 'Инженерия': [469],
    'ИИ и агенты': [453], 'SwiftUI': [420,409,341,318,313],
    'UIKit': [451,448,445,400,180], 'Дизайн': [148,131,111,22],
    'App Store': [387,89,57,50,37,17], 'Xcode': [193,108,98,73,160,198],
    'Apple TV': [104,101,165,170,173,376], 'Устройства': [380,275,268,252,153],
    'Заметки': [1,92,208], 'Проекты': [2]
}
topics = {n: key for key, ids in categories.items() for n in ids}
covers = {475:"vault",469:"balance",453:"agents"}
summaries = {
    475: "Как открыть старый архив Hider с паролем и скриптом на Python без установки старой версии macOS.",
    469: "Почему реализацию сложно сравнить со спецификацией и какие метрики помогают увидеть расхождения.",
    453: "Как приложениям, которые действуют от нашего имени, договориться о правах и доверии."
}

def fetch(kind):
    url = origin + "/wp-json/wp/v2/" + kind + "?status=publish&per_page=100&_fields=id,title,link,content,date,status"
    with urlopen(url, timeout=20) as response:
        rows = json.load(response)
        if int(response.headers["X-WP-Total"]) != len(rows):
            raise ValueError("Incomplete export, paginate the REST API")
        for row in rows:
            if row["status"] != "publish" or row["content"]["protected"]:
                raise ValueError("Unexpected non-public record")
            row['route'] = unquote(urlsplit(row['link']).path)
            row['kind'] = kind
        return rows

def media(href):
    url = urlsplit(href)
    if url.hostname not in ('127.0.0.1','egormerkushev.ru','pixelmixelgame.com') or uploads not in url.path:
        return None
    rel = Path(unquote(url.path.split(uploads)[1]))
    if rel.is_absolute() or '..' in rel.parts or rel.suffix.lower() not in {'.jpg','.jpeg','.png','.gif','.webp'}:
        return None
    src = site / uploads.strip('/') / rel
    if not src.is_file():
        return None
    dest = public / 'media' / rel
    dest.parent.mkdir(exist_ok=True, parents=True)
    shutil.copyfile(src,dest)
    return '/media/' + rel.as_posix()

def convert(row, routes):
    key = row['id']
    soup = BeautifulSoup(row['content']['rendered'], "html.parser")
    for node in soup.select('iframe,script'):
        src = node.get('src','')
        link = soup.new_tag('a',href=src.removesuffix('.js'))
        link.string = 'Открыть видео' if node.name=='iframe' else 'Посмотреть код на GitHub'
        node.replace_with(link)
    # Markdown cannot nest links inside inline code. Put the link outside.
    for node in soup.select('code > a:only-child'):
        code = node.parent
        if node.get_text() == code.get_text():
            node.extract()
            code.replace_with(node)
            node.string.wrap(soup.new_tag('code'))
    for node in soup.select('img'):
        src = node['src']
        mapped = media(src)
        if mapped:
            node['src'] = mapped
            node['alt'] = node.get('alt') or "Иллюстрация к статье"
            continue
        href = src.replace(origin, 'https://egormerkushev.ru')
        issues.append((key,href))
        if node.parent.name == 'a' and uploads in node.parent.get('href',''):
            node.parent.unwrap()
        if src.startswith(origin) or 'pixelmixelgame.com' in src:
            note = soup.new_tag('em')
            note.string = 'Изображение из старой версии блога не сохранилось.'
            node.replace_with(note)
        else:
            link = soup.new_tag('a',href=src)
            link.string = node.get('alt') or 'Иллюстрация на внешнем сайте'
            node.replace_with(link)
    for caption in soup.select('figcaption'):
        caption.name = 'p'
    for node in soup.select('a[href]'):
        href = node['href']
        node['href'] = media(href) or routes.get(href,href.replace(origin,'https://egormerkushev.ru'))
    for node in soup.select('pre > code'):
        node.unwrap()
    md = markdownify(str(soup),heading_style='ATX',bullets='-',escape_underscores=False,
                     autolinks=False,newline_style='BACKSLASH',strip=['span','figure','figcaption'])
    chunks = md.strip().removesuffix(chr(92)).split(chr(96)*3)
    for i in range(0, len(chunks), 2):
        prose = chunks[i].replace('\xa0',' ')
        prose = prose.replace(chr(92)+'\n'+chr(92)+'\n','\n\n')
        # Remove hard breaks at paragraph and list boundaries, never inside code.
        prose = re.sub(re.escape(chr(92)) + r'(?=\n(?:\n|[0-9]+[.)] ))', '', prose)
        prose = prose.replace('не сохранилось.*','не сохранилось.* ')
        chunks[i] = re.sub(r' +\n','\n',prose)
    md = (chr(96)*3).join(chunks).strip()
    if key == 2:  # Broken language flags in the archived PixelMixel page.
        md = md.replace('[?? English]', '[English]').replace(' [?? Русский]', ' · [Русский]')
    title = html.unescape(row['title']['rendered']).strip()
    meta = dict(title=title, date=row['date'][:10], path=row['route'], topic=topics.get(key,'Разработка'))
    if row['kind']=='pages':meta['kind']='page'
    if key in covers:meta['cover']=covers[key]+'.webp'
    if key == 451:
        meta['cover']='timing.svg'
        meta['summary']='Как синхронизировать вложенные анимации с помощью UIView.inheritedAnimationDuration.'
    if key in summaries:meta['summary']=summaries[key]
    path=articles/('wp-'+str(key))
    path.mkdir(parents=True)
    front=''.join(f'{k}: {v}\n' for k,v in meta.items())
    (path/'article.md').write_text('---\n'+front+'---\n\n'+md+'\n')

rows = fetch('posts') + fetch('pages')
routes = {origin + '/?p=' + str(row['id']):row['route'] for row in rows}
for row in rows:
    convert(row, routes)
for name in 'buildhunter markermap fkpm2 7of10 8ball dreams voxelrace'.split():
    dest = public / name
    shutil.copytree(site / name, dest, ignore=shutil.ignore_patterns('.*'))
    for file in dest.rglob('*.html'):
        body = file.read_text()
        # Keep the copied project self-contained regardless of the publishing prefix.
        depth = len(file.parent.relative_to(dest).parts)
        body = body.replace('"/'+name+'/', '"' + ('../'*depth or './'))
        file.write_text(body)
(target/'media-report.tsv').write_text(''.join(f'wp-{n}\t{url}\n' for n,url in issues))
print(len(rows),'documents,',len(issues),'missing or external images')
