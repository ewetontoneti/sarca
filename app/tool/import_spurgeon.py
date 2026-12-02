"""Importa o texto original (domínio público) de "Morning and Evening",
de C. H. Spurgeon, a partir da transcrição em texto puro da CCEL, e gera
tool/sources/spurgeon/spurgeon_en.json com 366 dias ("MM-DD"), cada um com
leitura da manhã e da noite:

  {"morning": {"ref", "refEn", "verseEn", "body": [...]}, "evening": {...}}

"ref" usa as abreviações do app (lib/core/bible/books.dart) e é conferida
no banco assets/db/biblia.sqlite (tradução 'blivre'). Quando o cabeçalho traz
mais de um versículo (alguns dias têm 2 ou 3), o primeiro vira ref/refEn/
verseEn e os demais vão em "extraVerses" (mesmo formato, sem body).

Uso:  python tool/import_spurgeon.py   (a partir da pasta app/)
"""

import json
import re
import sqlite3
import sys
from pathlib import Path

APP = Path(__file__).resolve().parent.parent
SRC = APP / 'tool' / 'sources' / 'spurgeon' / 'morneve.txt'
OUT = APP / 'tool' / 'sources' / 'spurgeon' / 'spurgeon_en.json'
BOOKS_DART = APP / 'lib' / 'core' / 'bible' / 'books.dart'
DB = APP / 'assets' / 'db' / 'biblia.sqlite'

MONTHS = ['January', 'February', 'March', 'April', 'May', 'June', 'July',
          'August', 'September', 'October', 'November', 'December']

# Nomes em inglês na ordem canônica (número do livro = posição + 1).
EN_BOOKS = [
    'Genesis', 'Exodus', 'Leviticus', 'Numbers', 'Deuteronomy', 'Joshua',
    'Judges', 'Ruth', '1 Samuel', '2 Samuel', '1 Kings', '2 Kings',
    '1 Chronicles', '2 Chronicles', 'Ezra', 'Nehemiah', 'Esther', 'Job',
    'Psalms', 'Proverbs', 'Ecclesiastes', 'Song of Solomon', 'Isaiah',
    'Jeremiah', 'Lamentations', 'Ezekiel', 'Daniel', 'Hosea', 'Joel', 'Amos',
    'Obadiah', 'Jonah', 'Micah', 'Nahum', 'Habakkuk', 'Zephaniah', 'Haggai',
    'Zechariah', 'Malachi', 'Matthew', 'Mark', 'Luke', 'John', 'Acts',
    'Romans', '1 Corinthians', '2 Corinthians', 'Galatians', 'Ephesians',
    'Philippians', 'Colossians', '1 Thessalonians', '2 Thessalonians',
    '1 Timothy', '2 Timothy', 'Titus', 'Philemon', 'Hebrews', 'James',
    '1 Peter', '2 Peter', '1 John', '2 John', '3 John', 'Jude', 'Revelation',
]
EN_ALIASES = {'Psalm': 'Psalms', 'Song of Songs': 'Song of Solomon'}
SINGLE_CHAPTER = {31, 57, 63, 64, 65}  # Obadias, Filemom, 2Jo, 3Jo, Judas

# 12 datas conferidas à mão no arquivo bruto (uma por mês, alternando).
EXPECTED = {
    ('01-01', 'morning'): ('Joshua 5:12', 'Js 5:12'),
    ('02-14', 'evening'): ('Luke 8:47', 'Lc 8:47'),
    ('03-15', 'morning'): ('2 Timothy 2:1', '2Tm 2:1'),
    ('04-09', 'evening'): ('Psalm 18:35', 'Sl 18:35'),
    ('05-20', 'morning'): ('Psalm 17:7', 'Sl 17:7'),
    ('06-13', 'evening'): ('Proverbs 30:8', 'Pv 30:8'),
    ('07-12', 'morning'): ('Jude 1', 'Jd 1:1'),
    ('08-30', 'evening'): ('Jeremiah 17:14', 'Jr 17:14'),
    ('09-05', 'morning'): ('Psalm 120:5', 'Sl 120:5'),
    ('10-31', 'evening'): ('Hosea 13:5', 'Os 13:5'),
    ('11-03', 'morning'): ('Acts 9:11', 'At 9:11'),
    ('12-25', 'evening'): ('Job 1:5', 'Jó 1:5'),
}

REF_LINE = re.compile(
    r'^(?:--)?((?:[1-3] )?[A-Z][a-z]+(?: of [A-Z][a-z]+)?) (\d+)(?::(\d+.*))?$')
HEADER = re.compile(r'^(Morning|Evening), (\w+) (\d+)$')
SEPARATOR = re.compile(r'^\s+_{20,}\s*$')

notes = []  # observações para imprimir no fim


def load_abbrevs():
    src = BOOKS_DART.read_text(encoding='utf-8')
    out = {}
    for m in re.finditer(r"Book\((\d+), '(\w+)', '([^']*)', '([^']*)', (\d+)\)",
                         src):
        out[int(m[1])] = m[4]
    assert len(out) == 66, len(out)
    return out


ABBREV = load_abbrevs()
EN_TO_NUM = {name: i + 1 for i, name in enumerate(EN_BOOKS)}


def convert_ref(ref_en, where):
    """'Song of Solomon 2:16, 17' -> (22, 2, 16, 17, 'Ct 2:16-17')."""
    m = REF_LINE.match(ref_en)
    if not m:
        raise ValueError(f'{where}: referência não reconhecida: {ref_en!r}')
    name = EN_ALIASES.get(m[1], m[1])
    book = EN_TO_NUM[name]
    chapter = int(m[2])
    verses = m[3]
    if verses is None:
        if book in SINGLE_CHAPTER:  # "Jude 20" = Judas 1:20
            verses, chapter = str(chapter), 1
        else:
            notes.append(f'{where}: sem versículo ({ref_en}); usado v. 1')
            verses = '1'
    nums = [int(x) for x in re.findall(r'\d+', verses)]
    vs = nums[0]
    ve = nums[-1]
    consecutive = all(b == a + 1 for a, b in zip(nums, nums[1:]))
    if len(nums) > 1 and not consecutive:
        notes.append(f'{where}: versículos não seguidos ({ref_en}); '
                     f'mantido só o v. {vs}')
        ve = vs
    if '-' in verses and ':' in verses:
        notes.append(f'{where}: intervalo entre capítulos ({ref_en}); '
                     f'mantido só o início')
        ve = vs
    text = f'{ABBREV[book]} {chapter}:{vs}' + (f'-{ve}' if ve != vs else '')
    return book, chapter, vs, ve, text


def paragraphs(lines):
    """Agrupa linhas em parágrafos (separados por linha vazia),
    guardando a indentação da primeira linha."""
    paras, cur = [], []
    for line in lines:
        if line.strip():
            cur.append(line)
        elif cur:
            paras.append(cur)
            cur = []
    if cur:
        paras.append(cur)
    return [(len(p[0]) - len(p[0].lstrip(' ')),
             ' '.join(l.strip() for l in p)) for p in paras]


def is_ref_para(indent, text):
    return indent == 2 and REF_LINE.match(text) is not None


def parse_entry(lines, where):
    paras = paragraphs(lines)
    if paras and re.match(r'^\[\d+\]Go [Tt]o (Morning|Evening) Reading$',
                          paras[0][1]):
        paras = paras[1:]
    verses = []
    i = 0
    while i + 1 < len(paras) and paras[i][1].startswith('"') \
            and is_ref_para(*paras[i + 1]):
        verses.append((paras[i][1], paras[i + 1][1].lstrip('-')))
        i += 2
    if not verses:
        raise ValueError(f'{where}: cabeçalho de versículo não encontrado')
    body = [t for _, t in paras[i:]]
    items = []
    for verse_en, ref_en in verses:
        book, ch, vs, ve, ref = convert_ref(ref_en, where)
        items.append({'ref': ref, 'refEn': ref_en, 'verseEn': verse_en,
                      '_key': (book, ch, vs, ve)})
    entry = items[0]
    if len(items) > 1:
        entry['extraVerses'] = items[1:]
    entry['body'] = body
    return entry


def parse(raw):
    lines = raw.splitlines()
    days = {}
    current, buf = None, []

    def flush():
        if current is None:
            return
        period, month, day = current
        key = f'{MONTHS.index(month) + 1:02d}-{int(day):02d}'
        slot = 'morning' if period == 'Morning' else 'evening'
        where = f'{key} {slot}'
        assert slot not in days.setdefault(key, {}), f'duplicado: {where}'
        days[key][slot] = parse_entry(buf, where)

    for line in lines:
        m = HEADER.match(line)
        if m:
            flush()
            current, buf = m.groups(), []
        elif current is not None and SEPARATOR.match(line):
            flush()
            current, buf = None, []
        elif current is not None:
            buf.append(line)
    flush()
    return days


def check_db(days):
    con = sqlite3.connect(DB)

    def exists(book, ch, v):
        return con.execute(
            "select 1 from verses where translation='blivre' and book=? "
            "and chapter=? and ? between verse and verse_end",
            (book, ch, v)).fetchone() is not None

    missing = []
    for key in sorted(days):
        for slot in ('morning', 'evening'):
            e = days[key][slot]
            for item in [e] + e.get('extraVerses', []):
                book, ch, vs, ve = item.pop('_key')
                if not (exists(book, ch, vs) and exists(book, ch, ve)):
                    missing.append(f'{key} {slot}: {item["refEn"]} -> '
                                   f'{item["ref"]} não existe no banco')
    con.close()
    return missing


def self_check(days):
    keys = sorted(days)
    assert len(keys) == 366, len(keys)
    assert '02-29' in days
    assert keys[0] == '01-01' and keys[-1] == '12-31'
    for k, d in days.items():
        for slot in ('morning', 'evening'):
            e = d.get(slot)
            assert e, f'{k} sem {slot}'
            assert e['body'] and all(p.strip() for p in e['body']), \
                f'{k} {slot} sem texto'
            assert e['verseEn'] and e['ref'] and e['refEn']
            for p in e['body']:
                assert not re.search(r'\[\d+\]', p), f'{k} {slot}: link solto'
    for (k, slot), (ref_en, ref) in EXPECTED.items():
        e = days[k][slot]
        assert e['refEn'] == ref_en, (k, slot, e['refEn'], ref_en)
        assert e['ref'] == ref, (k, slot, e['ref'], ref)


def main():
    raw = SRC.read_bytes().decode('utf-8')
    days = parse(raw)
    missing = check_db(days)
    self_check(days)
    ordered = {k: {'morning': days[k]['morning'],
                   'evening': days[k]['evening']} for k in sorted(days)}
    OUT.write_text(json.dumps(ordered, ensure_ascii=False, indent=1),
                   encoding='utf-8')
    n_par = sum(len(d[s]['body']) for d in ordered.values()
                for s in ('morning', 'evening'))
    n_extra = sum(len(d[s].get('extraVerses', [])) for d in ordered.values()
                  for s in ('morning', 'evening'))
    print(f'OK: {len(ordered)} dias, {2 * len(ordered)} leituras, '
          f'{n_par} parágrafos, {n_extra} versículos extras no cabeçalho')
    print(f'Gravado em {OUT}')
    print(f'Conferência das 12 datas: OK ({len(EXPECTED)} referências)')
    if notes:
        print('\nObservações:')
        for n in notes:
            print('  -', n)
    if missing:
        print('\nReferências que não existem no banco:')
        for m in missing:
            print('  -', m)
    else:
        print('\nTodas as referências existem no banco (blivre).')


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    main()
