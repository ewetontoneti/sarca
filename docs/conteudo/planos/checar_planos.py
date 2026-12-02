"""Confere planos temáticos: python docs/conteudo/planos/checar_planos.py <arquivo.json> [...]
Espelha as regras de planos de app/tool/content/content_validator.dart.
Arquivo = lista de {"id","title","intro","days":[{"refs":[...],"thought":opcional}]}."""
import io, json, re, sqlite3, sys
ROOT = 'C:/appbiblia/'
db = sqlite3.connect(ROOT + 'app/assets/db/biblia.sqlite')
src = io.open(ROOT + 'app/lib/core/bible/books.dart', encoding='utf-8').read()
BOOK = {abbr.lower().replace(' ', ''): int(n) for n, _u, _name, abbr in re.findall(
    r"Book\(\s*(\d+),\s*'([^']+)',\s*'([^']+)',\s*'([^']+)'", src)}
REF = re.compile(r'^([1-3]?)\s*([^\d\s]+)\.?\s*(\d+)(?:\s*[:.]\s*(\d+)(?:\s*-\s*(\d+))?)?$')
KEBAB = re.compile(r'^[a-z0-9]+(-[a-z0-9]+)*$')
BANNED = re.compile(r'(?<![^\W\d_])rez[aeioáé]\w*', re.I)

def ok_ref(ref):
    m = REF.match(ref.strip())
    if not m: return 'formato'
    book = BOOK.get((m[1] + m[2]).lower())
    if book is None: return 'livro desconhecido'
    ch = int(m[3])
    if m[4] is None:
        n = db.execute("select count(*) from verses where translation='blivre' and book=? and chapter=?", (book, ch)).fetchone()[0]
        return None if n else 'capítulo não existe'
    for v in range(int(m[4]), int(m[5] or m[4]) + 1):
        if not db.execute("select 1 from verses where translation='blivre' and book=? and chapter=? and verse<=? and verse_end>=?", (book, ch, v, v)).fetchone():
            return f'versículo {v} não existe'
    return None

def words(s): return len(re.findall(r'\w+', s))

allids, total = set(), 0
for f in (sys.argv[1:] if __name__ == "__main__" else []):
    errs = []
    for i, p in enumerate(json.load(io.open(f, encoding='utf-8'))):
        w = p.get('id', f'#{i+1}')
        if set(p) != {'id', 'title', 'intro', 'days'}: errs.append(f'{w}: chaves {sorted(p)}')
        if not KEBAB.match(w): errs.append(f'{w}: id não é kebab-case')
        if w in allids: errs.append(f'{w}: id repetido')
        allids.add(w)
        if not p.get('title', '').strip(): errs.append(f'{w}: título vazio')
        n = words(p.get('intro', ''))
        if not 40 <= n <= 120: errs.append(f'{w}: introdução com {n} palavras (40 a 120)')
        days = p.get('days', [])
        if not 5 <= len(days) <= 31: errs.append(f'{w}: {len(days)} dias (5 a 31)')
        texts = [p.get('title', ''), p.get('intro', '')]
        for d, day in enumerate(days, 1):
            if set(day) - {'refs', 'thought'}: errs.append(f'{w} dia {d}: chaves {sorted(day)}')
            refs = day.get('refs', [])
            if not 1 <= len(refs) <= 4: errs.append(f'{w} dia {d}: {len(refs)} passagens (1 a 4)')
            for r in refs:
                e = ok_ref(r)
                if e: errs.append(f'{w} dia {d}: {r}: {e}')
            if day.get('thought'): texts.append(day['thought'])
        for t in texts:
            if BANNED.search(t): errs.append(f'{w}: palavra barrada em "{t[:40]}"')
        total += 1
    for e in errs: print(f'{f}: {e}')
    print(f'{f}: {len(errs)} erro(s)')
