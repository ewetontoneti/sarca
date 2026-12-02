"""Confere um lote de devocionais (docs/conteudo/lotes/MM.json) antes de entrar no app.

Uso (na pasta C:\\appbiblia):  python docs/conteudo/lotes/checar_lote.py 03

Espelha as regras de app/tool/content/content_validator.dart e confere o lote
contra o calendário (título e versículo-chave de cada dia). Também imprime o
texto exato do versículo, que deve ser copiado para "verse.text".
Use --texto para só listar o texto dos versículos-chave do mês.
"""
import io
import json
import re
import sqlite3
import sys

ROOT = 'C:/appbiblia/'
DB = ROOT + 'app/assets/db/biblia.sqlite'
CAL = ROOT + 'docs/conteudo/calendario-devocionais.md'
DEVOS = ROOT + 'app/assets/content/pt/devocionais.json'
BOOKS = ROOT + 'app/lib/core/bible/books.dart'

db = sqlite3.connect(DB)


def book_map():
    src = io.open(BOOKS, encoding='utf-8').read()
    m = {}
    # Book(1, 'GEN', 'Gênesis', 'Gn', 50)
    for num, _usfm, name, abbr in re.findall(
            r"Book\(\s*(\d+),\s*'([^']+)',\s*'([^']+)',\s*'([^']+)'", src):
        m[abbr.lower().replace(' ', '')] = int(num)
    return m


BOOKS_BY_ABBR = book_map()
REF = re.compile(r'^([1-3]?)\s*([^\d\s]+)\.?\s*(\d+)\s*[:.]\s*(\d+)(?:\s*-\s*(\d+))?$')
INLINE = re.compile(r'\(([1-3]?\s*[^\W\d_]+\.?\s*\d+\s*[:.]\s*\d+(?:\s*-\s*\d+)?)\)')
BANNED = re.compile(r'(?<![^\W\d_])rez[aeioáé]\w*', re.I)
VOCE = re.compile(r'(?<![^\W\d_])vocês?(?![^\W\d_])', re.I)


def parse(ref):
    m = REF.match(ref.strip())
    if not m:
        return None
    book = BOOKS_BY_ABBR.get((m[1] + m[2]).lower())
    if book is None:
        return None
    v1 = int(m[4])
    v2 = int(m[5]) if m[5] else v1
    return book, int(m[3]), v1, v2


def blocks(tr, ref):
    p = parse(ref)
    if p is None:
        return None
    book, ch, v1, v2 = p
    out = []
    for v in range(v1, v2 + 1):
        row = db.execute(
            'select verse, text from verses where translation=? and book=? and chapter=? '
            'and verse<=? and verse_end>=? limit 1', (tr, book, ch, v, v)).fetchone()
        if row is None:
            return None
        if not out or out[-1][0] != row[0]:
            out.append(row)
    return out


def norm(s):
    s = s.replace('“', '"').replace('”', '"').replace('‘', "'").replace('’', "'")
    s = re.sub(r'\s+', ' ', s).strip()
    return re.sub(r''' ([.,;:!?"')\]])''', r'\1', s)


def calendar(month):
    rows = {}
    for line in io.open(CAL, encoding='utf-8'):
        if re.match(r'^\d\d-\d\d \|', line) and line.startswith(month + '-'):
            parts = [p.strip() for p in line.split('|')]
            rows[parts[0]] = {'title': parts[1], 'ref': parts[2], 'tr': parts[3]}
    return rows


def main():
    month = sys.argv[1]
    cal = calendar(month)
    existing = json.load(io.open(DEVOS, encoding='utf-8'))
    todo = {k: v for k, v in cal.items() if k not in existing}
    if '--texto' in sys.argv:
        for k, c in sorted(todo.items()):
            b = blocks(c['tr'], c['ref'])
            print(k, c['ref'], c['tr'], '|', ' '.join(t for _, t in b) if b else 'NÃO EXISTE')
        return
    lote = json.load(io.open(ROOT + f'docs/conteudo/lotes/{month}.json', encoding='utf-8'))
    errors = []
    missing = set(todo) - set(lote)
    extra = set(lote) - set(todo)
    for k in sorted(missing):
        errors.append(f'{k}: falta no lote')
    for k in sorted(extra):
        errors.append(f'{k}: não devia estar no lote (já existe ou não é deste mês)')
    titles = {v['title'].strip().lower(): k for k, v in existing.items()}
    for k, d in sorted(lote.items()):
        c = cal.get(k)
        if c is None:
            continue
        if d['title'] != c['title']:
            errors.append(f'{k}: título "{d["title"]}" difere do calendário "{c["title"]}"')
        if d['verse']['ref'] != c['ref'] or d['verse']['translation'] != c['tr']:
            errors.append(f'{k}: versículo difere do calendário ({c["ref"]} {c["tr"]})')
        b = blocks(d['verse']['translation'], d['verse']['ref'])
        if b is None:
            errors.append(f'{k}: referência não existe')
        elif norm(d['verse']['text']) != norm(' '.join(t for _, t in b)):
            errors.append(f'{k}: citação não bate; esperado: {" ".join(t for _, t in b)}')
        if d['verse']['translation'] != 'blivre' and blocks('blivre', d['verse']['ref']) is None:
            errors.append(f'{k}: referência não existe na BLIVRE')
        n = sum(len(p.split()) for p in d['body'])
        if not 150 <= n <= 250:
            errors.append(f'{k}: reflexão com {n} palavras (150 a 250)')
        for name in ('title', 'application', 'prayer'):
            if not d[name].strip():
                errors.append(f'{k}: {name} vazio')
        texts = [d['title'], d['verse']['text'], *d['body'], d['application'], d['prayer']]
        for t in texts:
            m = BANNED.search(t)
            if m:
                errors.append(f'{k}: palavra proibida "{m[0]}"')
        if VOCE.search(d['prayer']):
            errors.append(f'{k}: oração com "você"')
        for t in [*d['body'], d['application'], d['prayer']]:
            for m in INLINE.finditer(t):
                if blocks('blivre', m[1]) is None:
                    errors.append(f'{k}: referência entre parênteses não existe: {m[1]}')
        t = d['title'].strip().lower()
        if t in titles:
            errors.append(f'{k}: título repetido ({titles[t]})')
    for e in errors:
        print(e)
    print(f'{len(lote)} devocionais no lote, {len(errors)} erro(s)')
    sys.exit(1 if errors else 0)


if __name__ == '__main__':
    main()
