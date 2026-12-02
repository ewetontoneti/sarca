# Guia editorial dos devocionais do Sarça

Este guia vale para todo devocional do Sarça: os 366 do ano (inclusive 29/02) e os 4 especiais das datas móveis. O verificador automático (`app/tool/validate_content.dart`) confere as regras marcadas com ✔. As outras são conferidas pela revisão editorial de cada lote.

## Para quem escrevemos

O leitor é um crente evangélico brasileiro comum: pode ser da Assembleia, da Batista, da Presbiteriana ou da Metodista. Pode ser jovem ou idoso e ler no ônibus ou antes de dormir. Ele tem 2 minutos e quer uma palavra de Deus para o dia dele, não uma aula.

## Tom

- **Acolhedor e simples.** Frases curtas, palavras do dia a dia, sem jargão de seminário: nada de "hermenêutica", "soteriologia" ou "escatológico". Se um termo bíblico for necessário ("graça", "santificação"), explique em uma linha.
- **Bíblico.** O texto nasce do versículo-chave e volta a ele. A reflexão explica o versículo no contexto dele (quem fala, para quem, por quê) e só depois leva para a vida.
- **Concreto.** Cada texto tem **um exemplo da vida comum**: a conta que chegou, o filho que não liga, o exame médico, a fila do posto, a demissão, o almoço de domingo. Sem histórias inventadas com nome próprio ("Maria, 42 anos…").
- **Esperançoso, nunca triunfalista.** Deus é fiel no sofrimento; não prometemos que o sofrimento vai acabar amanhã.
- **Sem pregação de costume.** Não falamos de roupa, música, bebida, política partidária ou quem vota em quem.

## Formato

1. **Título**: até 6 palavras, sem ponto final. ✔ Nunca se repete no ano.
2. **Versículo-chave**: ✔ citado **literalmente** da BLIVRE ou da NBV, copiado do banco (`assets/db/biblia.sqlite`), nunca de memória. ✔ Nunca se repete no ano. Prefira a **NBV** (linguagem atual); use a BLIVRE quando a NBV parafrasear demais o ponto que o texto explica.
3. **Reflexão**: ✔ **150 a 250 palavras**, em 2 ou 3 parágrafos.
   - O 1º parágrafo situa o versículo.
   - O 2º explica a verdade central.
   - O 3º leva para a vida.

   Outras passagens podem ser citadas com a referência entre parênteses, ✔ e a referência precisa existir: "(Rm 8:28)".
4. **Aplicação**: 1 ou 2 frases com **uma ação concreta e pequena para hoje** ("Escreva…", "Ligue para…", "Antes de dormir, …").
5. **Oração**: 2 a 4 frases, ✔ com Deus tratado por **"tu" ou "Senhor"**, nunca "você". Termina com "Amém."

## Vocabulário

- ✔ "orar" e "oração", **nunca** "rezar".
- "Senhor", "Deus", "Jesus", "Espírito Santo". "Pai" na oração quando couber.
- O leitor é tratado por **"você"**. Deus, só por "tu" ou "Senhor".
- Português do Brasil, com acentuação correta.

## Temas que ficam de fora

Para servir a todas as denominações evangélicas, **não** tratamos como doutrina:

- dons espirituais (línguas, profecia, cura como doutrina);
- a forma do batismo (imersão, aspersão, idade);
- escatologia (arrebatamento, milênio, tribulação);
- predestinação e livre-arbítrio;
- dízimo como regra (pode-se falar de generosidade);
- santa ceia como doutrina (pode-se falar de lembrar a cruz).

Os textos que **falam** desses assuntos podem ser usados se o devocional ficar no ponto comum. Exemplo: Atos 2 para falar de **coragem para testemunhar**, não de línguas.

## Datas

- **Datas fixas** (Ano Novo 01/01, Natal 25/12, véspera 24/12, último dia 31/12): o texto pode dizer "hoje".
- **Datas móveis** (Sexta-feira Santa, Páscoa, Dia das Mães, Dia dos Pais) têm **devocional especial** (`devocionais_especiais.json`). O app troca sozinho no dia certo.
  - **Nenhum texto comum diz "hoje é Páscoa" ou "hoje é Dia das Mães".**
  - Entre o fim de março e o fim de abril, os textos comuns podem falar da cruz e da ressurreição sem data.
  - Em maio podem falar de mães e família; em agosto, de pais.
- Feriados civis (Carnaval, Tiradentes, Independência…) não entram.

## Variedade no ano

- Pelo menos 40 livros diferentes da Bíblia como versículo-chave. Mais ou menos metade do AT e metade do NT.
- Nenhuma ideia central repetida com outras palavras: antes de escrever, olhe os títulos e as aplicações do ano todo.
- Cada mês tem um **fio condutor leve** (ver `calendario-devocionais.md`). Não é série obrigatória: o texto de cada dia se entende sozinho.

## Modelo

Veja o devocional de **01/01** ("Misericórdias novas a cada manhã", Lm 3:22-23) e o de **25/12** ("Hoje nasceu o Salvador", Lc 2:11) em `app/assets/content/pt/devocionais.json`. Eles mostram:

- o tamanho certo;
- o 1º parágrafo situando o texto (Jeremias diante de Jerusalém destruída);
- o exemplo da vida comum ("a segunda-feira difícil, o exame médico, a conta que chega");
- a aplicação pequena e concreta;
- a oração curta.
