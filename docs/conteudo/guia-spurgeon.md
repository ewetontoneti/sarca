# Guia de tradução — "Manhã e Noite" (C. H. Spurgeon, 1865–1866)

Aprovado pelo dono em 2026-12-02: tradução **fiel**, no modelo de 01/01 (`app/assets/content/pt/spurgeon.json`).

## Fonte

- Texto original em inglês, organizado por data: `app/tool/sources/spurgeon/spurgeon_en.json` (chaves "MM-DD", com "morning"/"evening": `ref`, `refEn`, `verseEn`, `body`, às vezes `extraVerses`).
- Origem e domínio público: `app/tool/sources/spurgeon/FONTE.md`.

## Formato de saída

Lote em `docs/conteudo/spurgeon/<lote>.json`, um objeto `{"MM-DD": {"manha": leitura, "noite": leitura}}`. Cada leitura tem:

- `ref`: a mesma `ref` do arquivo em inglês (já na abreviação do app, ex.: "Js 5:12").
- `translation`: sempre `"blivre"`.
- `verseText`: o **trecho exato** da Bíblia Livre que corresponde ao que Spurgeon cita, copiado do texto que o conferidor imprime (`--texto`). Pode ser parte do versículo; nunca reescrito e nunca com as marcas [entre colchetes] da BLIVRE, a não ser que estejam no meio do trecho.
- `body`: lista de parágrafos (os mesmos parágrafos do original).
- `notes`: lista de `{"mark": "1", "text": "…"}`. No corpo, a nota aparece como `[1]` logo depois da palavra explicada. Sem notas = `[]`.

## Como traduzir

1. **Fidelidade:** todas as ideias, imagens e o tom do sermão ficam. Nada é resumido, cortado ou acrescentado. As posições teológicas dele (era batista e calvinista) são traduzidas como estão.
2. **Português de hoje:** frases muito longas podem ser divididas, sem perder ideia; nada de "vós" nem "tu" para o leitor.
   - O leitor ("thou", "beloved reader") vira **"você"**.
   - Deus e Jesus são tratados por **"tu"** com a conjugação correta ("tu és", "concede-nos", "guarda").
   - "We/us" fica "nós".
3. **Citações bíblicas no meio do texto:** traduza do inglês de forma natural e, quando o original dá a referência ou ela é clara, coloque-a entre parênteses no formato do app: "(Sl 95:1)", "(Hb 4:3)". A referência precisa existir. Na dúvida, não ponha referência.
4. **Notas de rodapé** (curtas, 1 a 2 frases): explicam o que um leitor comum de hoje não entenderia.
   - Termos antigos ("penhor", "sacabuxa").
   - Costumes vitorianos.
   - Personagens e livros ("Bunyan", "puritanos").
   - Alusões bíblicas não óbvias ("Mara").

   Não explique o óbvio. Em média 0 a 3 notas por leitura.
5. **Vocabulário:** "orar", nunca "rezar". "Senhor", "Espírito Santo", "Cristo", "graça", "pecado". Evite termos católicos que ele não usou.
6. **Tamanho:** o corpo fica parecido com o original. O verificador aceita de 200 a 700 palavras.

## Glossário fixo

| Inglês | Português |
|---|---|
| beloved / dear reader | querido leitor |
| believer | crente |
| saint(s) | santo(s) (no sentido bíblico: os crentes) |
| the Lord | o Senhor |
| Saviour / Redeemer | Salvador / Redentor |
| grace | graça |
| covenant | aliança |
| providence | providência |
| sanctification | santificação |
| fellowship / communion | comunhão |
| the world (sinful) | o mundo |
| backslider | quem se desviou |
| the Comforter | o Consolador |
| Canaan (heaven) | Canaã |
| tabernacle | tabernáculo |
| earnest (of inheritance) | penhor |

## Antes de entregar

Rode `python docs/conteudo/spurgeon/checar_spurgeon.py <lote>` até mostrar 0 erros.
