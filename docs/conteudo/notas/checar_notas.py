"""Confere um lote de notas de contexto: python docs/conteudo/notas/checar_notas.py <n>
Lote = docs/conteudo/notas/lote<n>.json, objeto {"Jo 3:16": "nota"}; deve ter
exatamente as referências do lote n em lista.json. Espelha as regras de
notas_contexto.json em app/tool/content/content_validator.dart."""
import io, json, re, sys
sys.path.insert(0, 'C:/appbiblia/docs/conteudo/planos')
from checar_planos import ok_ref, BANNED  # noqa: E402
INLINE = re.compile(r'\(([1-3]?\s*[^\W\d_]+\.?\s*\d+\s*[:.]\s*\d+(?:\s*-\s*\d+)?)\)')
n = int(sys.argv[1])
want = json.load(io.open('C:/appbiblia/docs/conteudo/notas/lista.json', encoding='utf-8'))[n - 1]
got = json.load(io.open(f'C:/appbiblia/docs/conteudo/notas/lote{n}.json', encoding='utf-8'))
errs = []
for r in set(want) - set(got): errs.append(f'{r}: falta a nota')
for r in set(got) - set(want): errs.append(f'{r}: não é deste lote')
for r, t in got.items():
    e = ok_ref(r)
    if e: errs.append(f'{r}: {e}')
    w = len(re.findall(r'\w+', t))
    if not 30 <= w <= 90: errs.append(f'{r}: {w} palavras (30 a 90)')
    if BANNED.search(t): errs.append(f'{r}: palavra barrada')
    for m in INLINE.finditer(t):
        e = ok_ref(m[1])
        if e: errs.append(f'{r}: referência no texto {m[1]}: {e}')
for e in errs: print(e)
print(f'lote {n}: {len(got)} notas, {len(errs)} erro(s)')
