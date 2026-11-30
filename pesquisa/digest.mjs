import fs from 'fs';
const dir = 'data', out = 'digest';
fs.mkdirSync(out, { recursive: true });
const stats = [];
for (const f of fs.readdirSync(dir)) {
  const a = JSON.parse(fs.readFileSync(`${dir}/${f}`));
  const rv = a.reviews.map(r => ({ ...r, text: r.text.replace(/\s+/g, ' ').trim() }));
  const neg = rv.filter(r => r.score <= 2).sort((x, y) => y.thumbs - x.thumbs);
  const mid = rv.filter(r => r.score === 3).sort((x, y) => y.thumbs - x.thumbs);
  const pos = rv.filter(r => r.score >= 4 && r.text.length > 60).sort((x, y) => y.thumbs - x.thumbs || y.text.length - x.text.length);
  const fmt = r => `[${r.score}★ ${r.thumbs}👍 ${String(r.date).slice(0, 10)}] ${r.text}`;
  const txt = [
    `# ${a.title} (${a.id})`,
    `Instalações: ${a.installs} | Nota: ${a.score?.toFixed(2)} | Avaliações: ${a.ratings} | Histograma: ${JSON.stringify(a.histogram)}`,
    `Grátis: ${a.free} | Compras no app: ${a.offersIAP} (${a.iapRange}) | Anúncios: ${a.containsAds} | Atualizado: ${new Date(a.updated).toISOString().slice(0, 10)} | Dev: ${a.developer}`,
    `## Descrição\n${a.description}`,
    `## Novidades\n${a.recentChanges || ''}`,
    `## Comentários NEGATIVOS (1-2★): ${neg.length}`, ...neg.map(fmt),
    `## Comentários NEUTROS (3★): ${mid.length}`, ...mid.map(fmt),
    `## Comentários POSITIVOS (4-5★, >60 caracteres): ${pos.length} de ${rv.filter(r => r.score >= 4).length}`, ...pos.slice(0, 600).map(fmt),
  ].join('\n');
  fs.writeFileSync(`${out}/${a.key}.md`, txt);
  stats.push({ app: a.key, total: rv.length, neg: neg.length, mid: mid.length, pos: rv.length - neg.length - mid.length, kb: Math.round(txt.length / 1024) });
}
console.table(stats);
