# Sarça: Bíblia e Devocional sem anúncios (design)

Data: 2026-11-30 · Status: rascunho para aprovação do dono

## 1. Intenção e o porquê

O dono quer uma família de apps cristãos em português. O primeiro é **Sarça**, uma Bíblia com devocional diário para evangélicos brasileiros, publicada primeiro na Play Store e depois no iPhone. O dono quer duas coisas ao mesmo tempo: **muita gente usando** e **renda de assinatura**.

A pesquisa leu 44.877 avaliações reais de 12 concorrentes (`pesquisa/concorrentes/*.md`) e encontrou uma brecha clara. Todos os grandes irritam o usuário com uma ou mais destas falhas:
- anúncios, inclusive de aposta e de conteúdo adulto, que tocam no culto;
- cobrança pelo que já foi grátis;
- perda de progresso;
- voz robótica;
- erros no texto;
- letra pequena.

A Sarça é o app que **não faz nada disso**. A bandeira dela é: *"Grátis. Sem propaganda. Para sempre."*

O nome vem de Êxodo 3:2 ("a sarça ardia e não se consumia"). A chama representa a sequência de dias de leitura.

## 2. Objetivos

1. Ser a Bíblia evangélica mais agradável da Play Store para o público 40+: letra grande, funcionamento sem internet e zero anúncio.
2. Criar hábito diário com devocional curto, versículo do dia no widget e notificação, planos de leitura e sequência de dias.
3. Converter de 1% a 2% dos usuários ativos em "Apoiador" com extras que são realmente novos.
4. Crescer de forma orgânica: compartilhamento de versículo no WhatsApp, widget, boas avaliações e loja bem feita.
5. Deixar a base de código pronta para o iPhone, para outros idiomas e para os próximos apps da família (Sarça Harpa).

## 3. Não-objetivos (fora desta versão)

- iPhone. O código é Flutter e já fica pronto, mas a publicação vem depois.
- Espanhol e inglês. O app já nasce traduzível, mas só português é publicado agora.
- Chat de IA ou qualquer IA rodando no app. O dono decidiu não ter custo de IA.
- Anúncios de qualquer tipo.
- Licenciar traduções pagas (ARA, NVI, ACF). O dono decidiu não pagar licença.
- App católico. Será outro app depois, porque a Bíblia católica tem 73 livros.
- Hinário. Será o app Sarça Harpa, depois deste.
- Voz humana gravada. O áudio usa a voz do próprio celular.
- Rede social, comentários públicos ou grupos.

## 4. Anti-objetivos (fracasso mesmo que "funcione")

- **Mover para o pago algo que já foi grátis.** Esse foi o maior erro do Glorify.
- **Perder o progresso de alguém** ao atualizar o app ou trocar de celular.
- **Cobrar para consertar um erro nosso.** Por exemplo, cobrar para restaurar a sequência perdida por bug.
- **Cobrar de surpresa** ou dificultar o cancelamento.
- **Compra que não restaura.** Essa falha aparece no Mr Rocco, no Oremus e no Rall.
- **Referência bíblica errada** em devocional ou imagem.
- **Linguagem que soe católica** ("rezar") ou que trate Deus por "você".
- **Notificação invasiva** que se sobrepõe a outros apps ou não pode ser desligada.
- Qualquer som inesperado. O app é usado dentro da igreja.

## 5. Restrições

- **Custo fixo perto de zero.** O dono já tem conta de desenvolvedor Google, uma VPS Hostinger com Easypanel e uma conta Supabase. Não há custo de licença nem de IA.
- **Público:** evangélicos de 35 a 75 anos, com muita gente de baixa visão. Usam o app no culto e em casa, às vezes com internet ruim.
- **Mercados:** todos os países lusófonos (Brasil, Portugal, Angola, Moçambique etc.), com textos em pt-BR.
- **Não há pastor revisor.** A qualidade do conteúdo é garantida pelo autor (Claude), por checagem automática das referências e pelo botão "reportar erro" em cada texto.
- **Google fica com 15%** das assinaturas.
- **A conta Google Play é de pessoa jurídica (CNPJ).** A empresa é a controladora dos dados na política de privacidade e na loja. A exigência de teste fechado com 12 testadores vale para contas pessoais. Mesmo assim, o builder confirma no Play Console e faz um teste fechado curto por qualidade.

## 6. Abordagens consideradas

| Abordagem | Prós | Contras | Decisão |
|---|---|---|---|
| **Flutter** | Um código só para Android e iPhone. UI totalmente personalizada e fluida. SDK oficial do Supabase. | O widget exige código nativo (Kotlin agora, Swift depois). | **Escolhida** (pelo Claude, com a delegação do dono) |
| React Native / Expo | Também é multiplataforma | Menos fluido com texto longo e animações. O widget também é nativo. | Descartada |
| Nativo Kotlin e depois Swift | Desempenho e widget perfeitos | Fazer o iPhone do zero dobra o trabalho | Descartada |

## 7. Decisões do dono (registradas como ele decidiu)

- **Primeiro app:** Bíblia + devocional, só evangélico.
- **Sem anúncios**, nem no plano grátis.
- **Sem IA** no app.
- **Sem licenças pagas.** O app usa apenas traduções com licença livre.
- **Modelo:** tudo o que é essencial é grátis para sempre, mais a assinatura **"Apoiador"** com extras.
- **Preços:** mensal **R$ 4,99** (US$ 0,99), anual **R$ 24,90** (US$ 4,99) e vitalício **R$ 49,90** (US$ 9,99).
- **Teste grátis de 7 dias**, só nos planos mensal e anual, com aviso no 5º dia. O vitalício não tem teste.
- **Português primeiro.** Espanhol e inglês vêm depois.
- **Nome e marca:** Sarça (proposta 1 de https://claude.ai/artifact/PJ7ReAMLRQ5PSnQC1ZHjoh).
- **Conteúdo:** escrito por Claude, sem revisor humano. O dono confia nesse processo.

## 8. Decisões do Claude (o dono delegou o "como")

### 8.1 Traduções bíblicas
- **Bíblia Livre (BLIVRE)**, licença CC BY 4.0 BR. É uma Almeida atualizada a partir de 1819, a leitura padrão do app. Fonte: https://ebible.org/porbr2018/
- **Nova Bíblia Viva (Biblica Open, 2007)**, licença CC BY-SA 4.0. Tem linguagem fácil e é usada no devocional e no modo "lado a lado". Fonte: https://ebible.org/details.php?id=poronbv
- Uma tela "Créditos e licenças" mostra a atribuição exigida por cada licença. Se o texto for alterado (por exemplo, correção de erro de digitação), as mudanças ficam listadas, como pede a CC BY-SA.
- Antes de importar, o builder **confirma** as licenças na página oficial e verifica se as duas são Bíblias completas de 66 livros. Se a NBV for incompleta, o app sai só com a BLIVRE, e a segunda tradução fica para depois.
- Uma revisão jurídica rápida das licenças é recomendada antes do lançamento.

### 8.2 O que é grátis e o que é do Apoiador

**Grátis para sempre:**
- **Leitor da Bíblia:** 2 traduções, modo lado a lado, busca, destaque em 6 cores, anotações e favoritos, e marcar capítulo como lido.
- **Leitura em voz alta:** usa a voz do celular, ajusta a velocidade, destaca o versículo sendo lido e continua tocando com a tela apagada.
- **Devocional do dia:** 365 textos de cerca de 2 minutos.
- **Versículo do dia** no widget e na notificação.
- **Planos básicos:** Bíblia em 1 ano, Novo Testamento em 90 dias, Salmos e Provérbios em 31 dias, e Evangelhos em 30 dias.
- **Progresso:** sequência de dias, % da Bíblia lida e conquistas simples.
- **Backup automático** em nuvem.
- **Acessibilidade:** fonte de 14 a 40 pt, fundos claro, sépia, cinza-escuro e preto, e compatibilidade com o TalkBack.
- **Modo culto:** tela sempre acesa, letra gigante, zero som e navegação rápida por livro e capítulo.
- **Compartilhar versículo** como imagem, com 6 modelos.
- **Botão "reportar erro"** em versículos e textos.

**Apoiador** (só extras novos):
1. **Manhã e Noite com Spurgeon**: 732 leituras traduzidas do original de 1865, que é de domínio público.
2. **Estudo do versículo**: referências cruzadas (dados do OpenBible.info, CC BY) e uma nota curta de contexto nos versículos mais lidos.
3. **Planos por tema**, cerca de 20 planos: ansiedade, luto, casamento, finanças, jovens, novos convertidos, Natal, Páscoa e outros.
4. **Diário de oração**: pedidos, lembrete para orar e marcação de "Deus respondeu ✅". Os pedidos ficam só no aparelho e não vão para a nuvem (ver 8.4).
5. **Imagens de versículo premium** (cerca de 40 modelos) e temas extras para o widget.
6. **Temas de cor do app** e **selo de Apoiador**.

**Correção em relação à conversa:** o "toque na palavra para ver o original em hebraico ou grego" **saiu desta versão**. Ele exige um texto em português ligado palavra a palavra aos números de Strong, e as traduções livres não têm isso. Fica no roadmap.

**Ao cancelar a assinatura:**
- os extras fecham;
- nenhum dado do usuário é apagado: o diário de oração fica guardado, só para leitura, e volta a ser editável se a pessoa assinar de novo;
- nada do plano grátis muda.

### 8.3 Conteúdo
- **Devocional diário (365 textos)**
  - Escrito por Claude em linha evangélica central, aceita por Assembleia, Batista, Presbiteriana e Metodista.
  - Evita temas que dividem as denominações: dons, forma do batismo, escatologia e predestinação.
  - Vocabulário: "orar", "Senhor", Deus tratado por "tu" ou "Senhor", nunca "você".
  - Cada texto segue o formato: versículo-chave → reflexão (150 a 250 palavras) → aplicação → oração curta.
- **Spurgeon:** a tradução fica fiel ao original. Notas de rodapé explicam termos antigos.
- **Planos temáticos:** uma introdução curta por plano e uma lista de passagens por dia.
- **Validação automática (obrigatória):**
  - Toda referência bíblica citada em qualquer conteúdo é conferida contra o banco do texto: livro, capítulo e versículo precisam existir.
  - Toda citação literal precisa bater com a tradução que diz citar.
  - Se a validação falhar, o build é bloqueado.
- **Calendário (decisão do Claude após a revisão):** o devocional e o Spurgeon seguem a **data do ano**. Todos leem o mesmo texto no mesmo dia, o que ajuda a compartilhar. Todo o conteúdo fica embutido no app e funciona sem internet. **O lançamento só acontece com o conteúdo completo**: os 365 devocionais e as 732 leituras de Spurgeon. Assim não existe "dia sem texto", e a data de lançamento pode ser qualquer uma. Os planos de leitura, como a Bíblia em 1 ano, começam no dia em que o usuário escolhe começar. A virada do ano tem teste automático, porque é a falha recorrente do app de liturgia.

### 8.4 Arquitetura

```
App Flutter (Android agora, iOS depois)
 ├─ Banco local SQLite (drift): Bíblia (2 traduções + busca FTS5), devocionais, Spurgeon, planos, referências cruzadas → embutido no app, sem internet
 ├─ Dados do usuário local-first (SQLite): destaques, notas, progresso, sequência, diário, configurações
 ├─ Sincronização → Supabase (Auth + Postgres + RLS)
 ├─ Notificações locais agendadas (sem servidor)
 ├─ Widget Android nativo (Kotlin, Glance/RemoteViews) via home_widget
 ├─ Voz: TTS do aparelho (flutter_tts)
 └─ Assinaturas: Google Play Billing via RevenueCat
VPS Hostinger/Easypanel → site sarca (landing, política de privacidade, termos, exclusão de conta)
   no subdomínio gratuito do Easypanel (HTTPS); domínio próprio é opcional e pode vir depois
```

- **Conta sem atrito e backup em duas camadas (decisão do Claude após a revisão, para o custo ficar perto de zero):**
  - **Camada 1, para todos e grátis:** o app usa o **Backup automático do Android**, que guarda o banco local do usuário na conta Google do próprio aparelho e o restaura num celular novo. O app funciona sem nenhuma conta criada.
  - **Camada 2, a nuvem Sarça:** só entra no Supabase quem toca em "Entrar com o Google". O app sugere isso na 3ª sessão ou ao chegar a 7 dias de sequência ("Proteja seu progresso"). Usuários anônimos **não** são criados no Supabase, então o plano gratuito (50 mil usuários ativos por mês, 500 MB) dura muito mais. Quando passar disso, o Pro custa US$ 25 por mês, valor que o dono já aceitou na conversa.
  - **Dados sensíveis (LGPD):** a fé do usuário é dado sensível pela LGPD. Por isso o **diário de oração nunca vai para o Supabase**: fica só no aparelho e no Backup automático do Android. Ao entrar com o Google, o usuário dá consentimento explícito, numa tela própria, para sincronizar o progresso, os destaques e as notas.
  - **Projetos únicos para a família:** existe um projeto Supabase e um projeto RevenueCat para todos os apps Sarça desde já. Os dados levam o identificador do app de origem. Se o Apoiador vai valer em todos os apps é decisão de negócio para depois, e a infraestrutura não precisará migrar.
- **Sincronização:**
  - Cada registro do usuário tem `id` UUID, `updated_at` e `deleted_at`. Em conflito, vence a última escrita.
  - A sincronização roda ao abrir, ao fechar e a cada mudança, com espera para agrupar mudanças.
  - Funciona sem internet e sincroniza quando a conexão volta.
- **Sequência de dias tolerante:**
  - **Um dia conta** quando o usuário lê o devocional do dia, ouve ou lê pelo menos 1 capítulo, ou completa o dia de um plano. Só abrir o app não conta. Essa é uma decisão do Claude.
  - O cálculo é feito localmente, pelo fuso do aparelho.
  - O usuário ganha **1 "dia de graça" automático por semana**.
  - A sequência **nunca** é cobrada nem perdida por erro técnico.
  - O histórico é guardado por dia, então dá para recalcular a sequência.
- **RevenueCat:** cuida da restauração de compra, do teste grátis, do iPhone depois e do estado de assinatura confiável. É gratuito até US$ 2,5 mil por mês de receita e cobra 1% acima disso. Foi escolhido porque a falha de restauração é uma das maiores reclamações contra os concorrentes.
- **Notificações:**
  - Versículo do dia, no horário escolhido (padrão 7h).
  - Lembrete do devocional e lembrete do diário de oração (este, do Apoiador).
  - Todas são locais, configuráveis e podem ser desligadas uma a uma.
  - Nenhuma aparece por cima de outros apps.
- **Erros e falhas:** Firebase Crashlytics, gratuito. Métricas mínimas de produto: instalações, ativos por dia e conversão. O builder escolhe a ferramenta, desde que seja gratuita e respeite a privacidade.
- **Idiomas:** todos os textos de interface ficam em arquivos ARB (i18n do Flutter), e o conteúdo fica separado por idioma.

### 8.5 Monetização: regras de comportamento
- **Sem paywall na abertura.** A oferta só aparece quando a pessoa toca num extra, e no máximo uma vez por semana em outros pontos.
- **Tela do Apoiador:** mostra os 6 extras, os 3 preços (com o anual destacado), "7 dias grátis", a frase "você ajuda a manter o app sem propaganda", o botão "Restaurar compra" e o caminho para cancelar.
- **5º dia do teste:** notificação "Seu teste termina em 2 dias" com link para gerenciar a assinatura.
- **Ajustes → Assinatura:** mostra o status, o botão para cancelar (leva à Play Store) e o botão para restaurar.
- **Preços regionais:** BRL nos valores decididos e USD nos outros países lusófonos (o builder ajusta pela paridade da Play Store).

### 8.6 Identidade visual
- **Paleta:**
  - Vinho `#2A0D12`
  - Brasa `#FF6A2A`
  - Chama `#FFD27A`
  - Cinza clara `#FBEEE3`
- O app tem tema claro e tema escuro, os dois derivados dessa paleta. O leitor tem fundo sépia e fundos neutros próprios, sem cores saturadas atrás do texto.
- **Fontes:** títulos em Bricolage Grotesque e leitura em Atkinson Hyperlegible. As duas são do Google Fonts, com licença OFL, e vão embutidas no app.
- **Ícone:** chama em degradê com o coração claro, sobre vinho, com uma linha de brasa na base. A versão final é vetorial, em formato adaptive icon do Android e em 512 px para a loja.
- **Tela inicial (aba "Hoje"):**
  - saudação e sequência 🔥;
  - cartão do versículo do dia;
  - blocos: Devocional, Plano atual, Continuar leitura e Ouvir.
- **Navegação:** Hoje · Bíblia · Planos · Eu.
- **Referência visual:** https://claude.ai/artifact/PJ7ReAMLRQ5PSnQC1ZHjoh

### 8.7 Loja (Play Store)
- **Título:** "Sarça: Bíblia e Devocional Sem Anúncios"
- **Descrição curta:** "Bíblia offline, devocional diário e versículo no widget. Sem nenhuma propaganda."
- **Vídeo de 30 segundos:** o roteiro está no artifact (abre com o anúncio de aposta no culto: "Isso nunca mais").
- **8 imagens da vitrine:**
  1. Sem propaganda
  2. Widget
  3. Letra grande e modo culto
  4. Sem internet
  5. Devocional
  6. Planos
  7. Progresso salvo
  8. WhatsApp
- **Lançamento:**
  - teste fechado com 12 ou mais testadores por 14 dias (exigência do Google para contas pessoais novas — o builder verifica se ela se aplica à conta do dono);
  - depois, lançamento gradual de 20% → 100%.
- **Pedido de avaliação:** o app pede nota no momento certo, depois de completar 7 dias de sequência ou terminar um plano. Nunca pede na abertura.

## 9. Medidas de sucesso
- Nota na loja de **4,8 ou mais**.
- Retenção no dia 30 **acima de 20%**.
- **1% a 2%** dos usuários ativos por mês viram Apoiadores.
- **Zero** reclamações de perda de progresso ou de compra não restaurada.

## 10. Roadmap depois do lançamento
1. Publicação no iPhone (exige o widget em Swift/WidgetKit).
2. Espanhol: Reina-Valera 1909 (domínio público), interface e conteúdo traduzidos.
3. Inglês: KJV e WEB (domínio público).
4. Sarça Harpa (hinário, com cautela de direitos sobre letras e gravações).
5. Interlinear ou Strong, se surgir um texto com licença livre e alinhado ao português.
6. App católico (marca a definir).

## 11. Fica a critério do builder
- Gerência de estado, estrutura de pastas e bibliotecas Flutter específicas (fora as citadas).
- Esquema exato das tabelas do Supabase, desde que tenha RLS por usuário.
- Formato de importação das Bíblias (USFM ou VPL do ebible.org) e o script de conversão.
- Animações e microinterações, dentro da identidade visual.
- Ferramenta de métricas, desde que gratuita e respeitosa à privacidade.
- Ordem de produção do conteúdo. O devocional dos primeiros 60 dias e o Spurgeon do primeiro mês ficam prontos no lançamento, e o restante é entregue antes de ser necessário, embutido em atualizações.
