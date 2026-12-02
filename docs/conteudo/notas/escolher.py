"""Escolhe ~300 versículos para notas de contexto (Plano 7, Tarefa 8).
Critérios: versículos do dia do app + mais votados no OpenBible.info
(soma dos votos como origem e destino). Grava docs/conteudo/versiculos-com-nota.md
e docs/conteudo/notas/lista.json (6 lotes de 50).
Uso (em C:\appbiblia): python docs/conteudo/notas/escolher.py"""
import collections, io, json, re
ROOT = 'C:/appbiblia/'
OSIS = ('Gen Exod Lev Num Deut Josh Judg Ruth 1Sam 2Sam 1Kgs 2Kgs 1Chr 2Chr Ezra Neh Esth Job Ps Prov '
        'Eccl Song Isa Jer Lam Ezek Dan Hos Joel Amos Obad Jonah Mic Nah Hab Zeph Hag Zech Mal Matt Mark '
        'Luke John Acts Rom 1Cor 2Cor Gal Eph Phil Col 1Thess 2Thess 1Tim 2Tim Titus Phlm Heb Jas 1Pet '
        '2Pet 1John 2John 3John Jude Rev').split()
src = io.open(ROOT + 'app/lib/core/bible/books.dart', encoding='utf-8').read()
ABBR = {int(n): a for n, _u, _name, a in re.findall(r"Book\(\s*(\d+),\s*'([^']+)',\s*'([^']+)',\s*'([^']+)'", src)}
NUM = {o: i + 1 for i, o in enumerate(OSIS)}

votes = collections.Counter()
for i, line in enumerate(io.open(ROOT + 'app/tool/sources/openbible/cross_references.txt', encoding='utf-8')):
    if i == 0: continue
    a, b, v = line.rstrip('\n').split('\t')
    for r in (a, b.split('-')[0]):
        bk, c, vs = r.split('.')
        votes[f'{ABBR[NUM[bk]]} {c}:{vs}'] += int(v)

vod = json.load(io.open(ROOT + 'app/assets/content/pt/versiculos_do_dia.json', encoding='utf-8'))
def score(ref):  # intervalo: usa o 1º versículo
    m = re.match(r'(.+ \d+:\d+)', ref); return votes[m[1]]
chosen, seen = [], set()
vod_refs = sorted(set(vod.values()), key=score, reverse=True)
top = [r for r, _ in votes.most_common(2000)]
def first(ref): return re.match(r'(.+ \d+:\d+)', ref)[1]
# metade dos versículos do dia (os mais citados), metade dos mais votados
for r in vod_refs[:150]:
    chosen.append(r); seen.add(first(r))
for r in top:
    if len(chosen) >= 300: break
    if r not in seen:
        chosen.append(r); seen.add(r)
order = {a: n for n, a in ABBR.items()}
def key(r):
    m = re.match(r'(.+) (\d+):(\d+)', r); return (order[m[1]], int(m[2]), int(m[3]))
chosen.sort(key=key)
lotes = [chosen[i::6] for i in range(6)]  # cada lote mistura AT e NT
for l in lotes: l.sort(key=key)
json.dump(lotes, io.open(ROOT + 'docs/conteudo/notas/lista.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
with io.open(ROOT + 'docs/conteudo/versiculos-com-nota.md', 'w', encoding='utf-8', newline='\n') as f:
    f.write('# Versículos com nota de contexto (300)\n\nGerado por docs/conteudo/notas/escolher.py: 150 versículos do dia mais citados + 150 mais votados no OpenBible.info.\n\n')
    for i, l in enumerate(lotes, 1):
        f.write(f'## Lote {i}\n\n' + ', '.join(l) + '\n\n')
print(len(chosen), [len(l) for l in lotes])
