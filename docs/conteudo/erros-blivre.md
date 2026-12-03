# Erros de digitação achados no texto da Bíblia Livre (BLIVRE)

**Todos corrigidos em 2026-12-03** (banco da Bíblia versão 7). As correções ficam em
`app/tool/build_bible_db.dart` (lista `_blivreFixes`) e na limpeza automática de
`app/tool/bible_import/vpl_parser.dart` (espaço que faltava depois da pontuação).
A lista pública do que foi alterado está em `app/assets/legal/changes_blivre.md`.

Achou um erro novo? Acrescente uma linha em `_blivreFixes`, rode
`dart run tool/build_bible_db.dart` e depois `dart run tool/validate_content.dart`
(o verificador avisa se algum devocional ou leitura do Spurgeon citava o trecho antigo).

| Onde | Erro | Correção |
|---|---|---|
| Ct 1:7 | "meio- dia" | "meio-dia" |
| Os 3:1 | "assim como SENHOR ama" | "assim como o SENHOR ama" |
| Ez 36:37 | "permitirei serei buscado" | "permitirei ser buscado" |
| Is 62:12 | "Desemparada" | "Desamparada" |
| Rm 5:1 | nota técnica "RP, TR, NA e SBL: temos" no texto | removida |
| Jo 1:18, Lc 18:4 | "Ningúem" | "Ninguém" |
| Sl 94:19 | "mulitdão" | "multidão" |
| ~80 versículos | espaço faltando depois da pontuação ("mim.Porém") | regra automática |
| ~25 versículos | palavra repetida ("sobre sobre", "te te") | removida |
| ~10 versículos | hífen solto ("Todo- Poderoso") | juntado |
