"""Junta lotes revisados do Spurgeon no app: python docs/conteudo/spurgeon/juntar_spurgeon.py 01a 01b"""
import io, json, sys
F = 'app/assets/content/pt/spurgeon.json'
data = json.load(io.open(F, encoding='utf-8'))
for lote in sys.argv[1:]:
    part = json.load(io.open(f'docs/conteudo/spurgeon/{lote}.json', encoding='utf-8'))
    clash = set(part) & set(data)
    assert not clash, f'já existem: {sorted(clash)}'
    data.update(part)
ordered = {k: data[k] for k in sorted(data)}
io.open(F, 'w', encoding='utf-8', newline='\r\n').write(json.dumps(ordered, ensure_ascii=False, indent=2) + '\n')
print(len(ordered), 'dias de Spurgeon no app')
