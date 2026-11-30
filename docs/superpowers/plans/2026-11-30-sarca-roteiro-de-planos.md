# Sarça: roteiro de planos de construção

Spec: `docs/superpowers/specs/2026-11-30-sarca-biblia-design.md`

O design cobre vários subsistemas independentes. Por isso a construção foi dividida em 8 planos. Cada um termina com um app que funciona e pode ser testado no celular. Os planos são feitos em ordem, e cada um só é detalhado quando o anterior termina, para aproveitar o que foi aprendido no caminho.

| # | Plano | Entrega | Depende de |
|---|---|---|---|
| 1 | **Fundação e leitor da Bíblia offline** | Projeto Flutter, identidade visual, 2 traduções embutidas, leitor, lado a lado, busca, fonte de 14 a 40, fundos, modo culto e créditos | — |
| 2 | **Dados do usuário local-first** | Banco do usuário (UUID, `updated_at`, `deleted_at`), destaques em 6 cores, notas, favoritos, capítulo lido, % lida, sequência tolerante com dia de graça, conquistas e Backup automático do Android | 1 |
| 3 | **Conteúdo e aba Hoje** | Formato do conteúdo, validador que bloqueia o build (referência existe e citação literal bate), devocional pela data do ano, versículo do dia, 4 planos básicos, teste da virada do ano, aba Hoje e aba Planos | 1, 2 |
| 4 | **Voz, notificações, widget e compartilhar** | TTS com velocidade, destaque do versículo e tela apagada; notificações locais configuráveis; widget Android (Kotlin, home_widget); imagem de versículo em 6 modelos; "reportar erro" | 1–3 |
| 5 | **Conta e nuvem** | Entrar com o Google, tela de consentimento (LGPD), sincronização Supabase com RLS, o diário nunca sobe, exclusão de conta e site (landing, privacidade, termos e exclusão) no Easypanel | 2 |
| 6 | **Apoiador** | RevenueCat, tela do Apoiador, teste de 7 dias com aviso no 5º dia, restaurar compra, Ajustes → Assinatura, regra de "oferta no máximo 1×/semana", os 6 extras e o comportamento ao cancelar | 3–5 |
| 7 | **Produção de conteúdo** | 365 devocionais, 732 leituras de Spurgeon com notas, cerca de 20 planos temáticos e notas de contexto, tudo aprovado pelo validador | 3 (formato e validador) |
| 8 | **Lançamento** | Crashlytics e métricas mínimas, ícone adaptativo, pedido de avaliação no momento certo, assinatura do app, ficha da loja, teste fechado e lançamento gradual | todos |

O plano 7 roda em paralelo aos planos 4 a 6 assim que o plano 3 fixar o formato e o validador.

**Nota sobre o spec:** a seção 11 diz que "60 dias de devocional no lançamento" bastam. A seção 8.3, decidida depois da revisão, diz que o lançamento só acontece com o conteúdo completo. Vale a 8.3: o plano 8 bloqueia o lançamento sem os 365 devocionais e as 732 leituras de Spurgeon.
