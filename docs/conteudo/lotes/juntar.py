"""Junta lotes revisados no app: python docs/conteudo/lotes/juntar.py 01 02 03"""
import io, json, sys
F = 'app/assets/content/pt/devocionais.json'
data = json.load(io.open(F, encoding='utf-8'))
for m in sys.argv[1:]:
    lote = json.load(io.open(f'docs/conteudo/lotes/{m}.json', encoding='utf-8'))
    clash = set(lote) & set(data)
    assert not clash, f'já existem: {sorted(clash)}'
    data.update(lote)
ordered = {k: data[k] for k in sorted(data)}
io.open(F, 'w', encoding='utf-8', newline='\r\n').write(json.dumps(ordered, ensure_ascii=False, indent=2) + '\n')
print(len(ordered), 'devocionais no app')
