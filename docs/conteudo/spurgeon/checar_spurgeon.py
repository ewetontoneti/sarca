"""Confere um lote do Spurgeon (docs/conteudo/spurgeon/<lote>.json).

Uso (na pasta C:\\appbiblia):
  python docs/conteudo/spurgeon/checar_spurgeon.py 01a            # confere o lote
  python docs/conteudo/spurgeon/checar_spurgeon.py 01a --texto    # mostra os versículos (BLIVRE)

Lotes: MMa = dias 01 a 15 do mês MM; MMb = dias 16 ao fim.
Espelha as regras do Spurgeon em app/tool/content/content_validator.dart.
"""
import io
import json
import re
import sqlite3
import sys

ROOT = 'C:/appbiblia/'
DB = ROOT + 'app/assets/db/biblia.sqlite'
EN = ROOT + 'app/tool/sources/spurgeon/spurgeon_en.json'
DONE = ROOT + 'app/assets/content/pt/spurgeon.json'
BOOKS = ROOT + 'app/lib/core/bible/books.dart'

db = sqlite3.connect(DB)
src = io.open(BOOKS, encoding='utf-8').read()
BOOK = {abbr.lower().replace(' ', ''): int(n) for n, _u, _name, abbr in re.findall(
    r"Book\(\s*(\d+),\s*'([^']+)',\s*'([^']+)',\s*'([^']+)'", src)}
REF = re.compile(r'^([1-3]?)\s*([^\d\s]+)\.?\s*(\d+)\s*[:.]\s*(\d+)(?:\s*-\s*(\d+))?$')
INLINE = re.compile(r'\(([1-3]?\s*[^\W\d_]+\.?\s*\d+\s*[:.]\s*\d+(?:\s*-\s*\d+)?)\)')
BANNED = re.compile(r'(?<![^\W\d_])rez[aeioáé]\w*', re.I)
MARK = re.compile(r'\[(\d+)\]')
# Leitura trocada por decisão do dono: a ref difere do original de propósito.
TROCADAS = {'05-29 noite', '11-05 manha'}  # Faith's Checkbook, 29 de maio e 5 de novembro


def blocks(ref):
    m = REF.match(ref.strip())
    if not m:
        return None
    book = BOOK.get((m[1] + m[2]).lower())
    if book is None:
        return None
    v1 = int(m[4])
    v2 = int(m[5]) if m[5] else v1
    out = []
    for v in range(v1, v2 + 1):
        row = db.execute(
            "select verse, text from verses where translation='blivre' and book=? and chapter=? "
            'and verse<=? and verse_end>=? limit 1', (book, int(m[3]), v, v)).fetchone()
        if row is None:
            return None
        if not out or out[-1][0] != row[0]:
            out.append(row)
    return out


def norm(s):
    s = s.replace('“', '"').replace('”', '"').replace('‘', "'").replace('’', "'")
    s = re.sub(r'\s+', ' ', s).strip()
    return re.sub(r''' ([.,;:!?"')\]])''', r'\1', s)


def days_of(lote):
    month, half = lote[:2], lote[2]
    en = json.load(io.open(EN, encoding='utf-8'))
    keys = sorted(k for k in en if k.startswith(month + '-'))
    keys = [k for k in keys if (int(k[3:]) <= 15) == (half == 'a')]
    return en, keys


def main():
    lote = sys.argv[1]
    en, keys = days_of(lote)
    done = json.load(io.open(DONE, encoding='utf-8'))
    todo = [k for k in keys if k not in done]
    if '--texto' in sys.argv:
        for k in todo:
            for p in ('morning', 'evening'):
                r = en[k][p]
                b = blocks(r['ref'])
                print(f"{k} {p} {r['ref']} | EN: {r['verseEn']} | BLIVRE: "
                      f"{' '.join(t for _, t in b) if b else 'NÃO EXISTE'}")
        return
    data = json.load(io.open(ROOT + f'docs/conteudo/spurgeon/{lote}.json', encoding='utf-8'))
    errors = [f'{k}: falta no lote' for k in todo if k not in data]
    errors += [f'{k}: não devia estar no lote' for k in data if k not in todo]
    for k, day in sorted(data.items()):
        for part, en_part in (('manha', 'morning'), ('noite', 'evening')):
            at = f'{k} {part}'
            r = day.get(part)
            if not r:
                errors.append(f'{at}: falta')
                continue
            if set(r) != {'ref', 'translation', 'verseText', 'body', 'notes'}:
                errors.append(f'{at}: chaves erradas {sorted(r)}')
                continue
            if r['ref'] != en[k][en_part]['ref'] and at not in TROCADAS:
                errors.append(f"{at}: ref {r['ref']} difere do original {en[k][en_part]['ref']}")
            if r['translation'] != 'blivre':
                errors.append(f'{at}: translation deve ser blivre')
            b = blocks(r['ref'])
            if b is None:
                errors.append(f'{at}: referência não existe')
            else:
                full = norm(' '.join(t for _, t in b))
                q = norm(r['verseText'])
                if not q or q not in full:
                    errors.append(f'{at}: verseText não é trecho exato da BLIVRE: "{full}"')
            used = {m for p in r['body'] for m in MARK.findall(p)}
            declared = {n['mark'] for n in r['notes']}
            for m in sorted(used - declared):
                errors.append(f'{at}: [{m}] sem nota')
            for m in sorted(declared - used):
                errors.append(f'{at}: nota {m} não usada')
            n = sum(len(p.split()) for p in r['body'])
            if not 200 <= n <= 700:
                errors.append(f'{at}: leitura com {n} palavras (200 a 700)')
            texts = [r['verseText'], *r['body'], *(x['text'] for x in r['notes'])]
            for t in texts:
                m = BANNED.search(t)
                if m:
                    errors.append(f'{at}: palavra proibida "{m[0]}"')
            for t in texts[1:]:
                for m in INLINE.finditer(t):
                    if blocks(m[1]) is None:
                        errors.append(f'{at}: referência entre parênteses não existe: {m[1]}')
    for e in errors:
        print(e)
    print(f'{len(data)} dias no lote, {len(errors)} erro(s)')
    sys.exit(1 if errors else 0)


if __name__ == '__main__':
    main()
