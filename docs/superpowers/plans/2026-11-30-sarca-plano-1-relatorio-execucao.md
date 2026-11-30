# Plano 1 — relatório de execução (decisões e pendências)
Setup: Ruling: trabalho direto na branch main — repositório recém-criado, vazio, dono pediu execução direta — custo se errado: nenhum (sem histórico a proteger).
Pre-flight: T2→T3 (kBooks/bookByUsfm) ok; T3→T4 esquema SQL é o contrato, ok; T4→T7/8/9/11 BibleRepository ok; T6→T7/8/9/10 ReaderSettings ok; T7→T9 initialVerse é adicionado na T9 (declarado lá) ok; T7→T10 VerseList ok. Sem conflitos.
Task 1: Ruling: Bricolage Grotesque só existe como fonte variável no google/fonts — usada a variável (pesos via FontVariation) — custo se errado: títulos com peso errado, corrigível.
Task 1: Ruling: Android SDK instalado com a nova CLI `android sdk` (sdkmanager descontinuado); `flutter doctor` acusa "license status unknown", licença presente em Sdk/licenses — build real da Tarefa 7/11 confirma — custo: atraso se o build falhar.
Task 1: Ruling: l10n com output-dir lib/l10n e nullable-getter false (flutter_gen sintético foi descontinuado) — custo: nenhum.
Task 1: Ruling: autor git local = Romero <e-mail do dono>, core.autocrlf=false — custo: nenhum.
Task 1: complete (commits root..dc3777d, tests: flutter test test/smoke_test.dart → 1 passed; flutter analyze → No issues)
Task 2: Ruling: chapterIndex/chapterAt/isValidPos/kTotalChapters ficam em chapter_nav.dart (a Tarefa 7 precisaria deles) e removeAccents fica público em bible_ref.dart — custo: nenhum.
Task 2: complete (commits dc3777d..79eeb36, tests: flutter test test/core/bible → 00:01 +8: All tests passed!)
Task 3: Ruling: licença real da Bíblia Livre é CC BY 3.0 BR (spec dizia 4.0 BR) — mesmas permissões (uso comercial com atribuição); seguido sem parar, avisar o dono no relatório final — custo se errado: troca de texto de atribuição.
Task 3: Ruling: VPL do ebible usa códigos próprios (SOL, JOH, PHI…), não USFM — mapeamento kVplCodes no parser — custo: nenhum.
Task 3: Ruling: VPL não tem faixas "1-2"; versículo combinado é deduzido de lacuna na numeração (Mc 5:18 → 18-19); versículo vazio (At 28:29) é pulado e não estende o anterior — custo: se outra fonte usar faixas, ajustar parser.
Task 3: Ruling: CLI não baixa sozinha (evita dependência de zip); instrução de curl no topo do arquivo; gera também assets/legal/changes_<id>.md (consumido na Tarefa 11) — custo: nenhum.
Task 3: Ruling: colchetes da Bíblia Livre ([como]) mantidos como parte do texto (palavras acrescentadas pelos tradutores); só o espaçamento interno foi normalizado — custo: exibição com colchetes; dá para estilizar depois.
Task 3: complete (commits 79eeb36..b2dc090, tests: flutter test test/tool → 00:01 +11: All tests passed!)
Task 4: Ruling: busca devolve o versículo inteiro com highlight() em vez de snippet() de 24 palavras — mais legível para o público 40+; campo continua 'snippet' — custo: resultados mais longos na lista.
Task 4: Ruling: bibleRepositoryProvider é FutureProvider<BibleRepository> (instalação é assíncrona); testes sobrescrevem com overrideWith((ref) async => fake) — custo: nenhum.
Task 4: complete (commits b2dc090..9d2c888, tests: flutter test test/data → 00:00 +11: All tests passed!)
Task 5: Ruling: no tema claro, primary = brasaEscura #B3400F (brasa pura #FF6A2A sobre cinza clara tem contraste ~2,6 < 4,5); brasa vira secondary para destaques — custo: tom de laranja mais escuro em botões/links.
Task 5: Ruling: rotas filhas (/biblia/livros, /eu/leitura, /eu/creditos…) entram nas tarefas que criam as telas; routerProvider é Provider<GoRouter> — custo: nenhum.
Task 5: Ruling: android/gradle.properties com -Xmx2G (notebook tem 5,7 GB RAM; com 8G o daemon do Gradle morreu no 1º build) — custo: build mais lento.
Task 5: complete (commits 9d2c888..ca99d27, tests: flutter test → 00:10 +35: All tests passed!)
Task 5: Ruling: commit ca99d27 saiu com 6 avisos do analyze (só estilo); corrigidos no commit seguinte; 1º APK debug gerado com sucesso (Gradle -Xmx2G) — custo: nenhum.
Task 6: Ruling: prévia usa o texto exato de João 1:1 da Bíblia Livre ('No princípio era a Palavra…'), não 'o Verbo' do plano — regra do spec: citação literal deve bater com a tradução — custo: nenhum.
Task 6: Ruling: número do versículo usa brasaEscura nos fundos claro/sépia (contraste), chama nos escuros; teste exige contraste texto/fundo ≥ 7 — custo: nenhum.
Task 6: Ruling: A−/A+ acessíveis via tooltip (TalkBack lê); teste usa find.byTooltip — custo: nenhum.
Task 6: complete (commits c81bdc3..0fecff3, tests: flutter test → 00:13 +45: All tests passed!)
Task 7: Ruling: um bloco por versículo (ListView) em vez de texto corrido num só Text.rich — mais claro com letra grande, permite rolar até versículo (T9) e destacar (Plano 2) — custo: visual menos 'livro impresso'.
Task 7: Ruling: currentTranslationProvider cai na 1ª tradução do banco se a salva não existir; PickerGrid compartilhado (livros/capítulos, ≥64dp, sem som) e BookPicker/ChapterPicker aceitam onBook/returnTo para o modo culto (T10) — custo: nenhum.
Task 7: complete (commits 0fecff3..507d9ec, tests: flutter test → 00:18 +53: All tests passed!)
Task 8: Ruling: VerseText extraído de VerseList e reusado no lado a lado (mesmo visual e rótulo TalkBack) — custo: nenhum.
Task 8: Ruling: tela estreita empilha com borda lateral na 2ª tradução; ao escolher como principal a tradução que estava no lado a lado, as duas trocam de lugar — custo: nenhum.
Task 8: Ruling: dart format aplicado em lib/ e test/ (estilo novo do Dart 3.12) — custo: diff de formatação neste commit.
Task 8: complete (commits 094a8a9..7cc74ad, tests: flutter test → 00:32 +59: All tests passed!)
Task 9: Ruling: VerseList passou a SingleChildScrollView+Column (capítulo inteiro montado; máx. 176 versículos no Sl 119) para rolar até o versículo com Scrollable.ensureVisible e destacar 2 s — custo: mais widgets por página em capítulos longos.
Task 9: Ruling: versículo a destacar passa por pendingVerseProvider (pos + verso), limpo ao fim do destaque; combinado 18-19 destaca o bloco que contém o versículo — custo: nenhum.
Task 9: Ruling: notebook ficou sem memória (commit 0,6 GB); parei os daemons Gradle/Kotlin que sobraram do build (gradlew --stop) — custo: próximo build Android reabre o daemon.
Task 9: complete (commits fac7b2f..45947ff, tests: flutter test → 00:44 +65: All tests passed!)
Task 10: Ruling: modo culto é rota de topo /culto (fora das abas) para tela cheia sem barra inferior; seletores em /culto/livros mantêm o modo e a tela acesa — custo: nenhum.
Task 10: Ruling: PopScope no modo culto — 'voltar' do Android leva à Bíblia em vez de fechar o app (teste adicionado, não estava no plano) — custo: nenhum.
Task 10: Ruling: tooltips 'Capítulo anterior'/'Próximo capítulo'; o botão do meio mostra 'Livro cap' e abre o seletor — custo: nenhum.
Task 10: complete (commits a2a2506..892c039, tests: flutter test → 00:49 +72: All tests passed!)
Task 11: Ruling: teste de créditos verifica 'CC BY 3.0 BR' (licença real) em vez de 'CC BY 4.0' do plano — custo: nenhum.
Task 11: Ruling: assetTextLoaderProvider torna a leitura de assets substituível; nos testes lê o arquivo real do disco (rootBundle não conclui no relógio falso) — custo: nenhum.
Task 11: Ruling: licenças OFL das fontes registradas no LicenseRegistry (aparecem em 'Licenças dos componentes') — custo: nenhum.
Task 11: Ruling: sem celular conectado e sem RAM para emulador (5,7 GB); passos (b)(c)(d) verificados com teste no banco real (real_bible_db_test.dart); (a) abertura <3 s, (e) visual fonte 40/preto, (f) tela acesa 2 min e (g) TalkBack ficam para o dono testar no celular com o APK — custo: falha só de aparelho passaria despercebida até o teste do dono.
Task 11: complete (commits 892c039..7ba519f, tests: flutter test → 76 passed + real_bible_db_test 5 passed; analyze limpo)
Final review: revisor novo (opus) — 0 Critical, 7 Important, 10 Minor.
Final: re-grade: Minor 4 (ensureVisible move o PageView horizontal) → Important (página pode ficar torta); Minor 7 (nome "sarca" sob o ícone) → Important (todo usuário vê). Demais Minor ficam como minor.
Final: fixed I1 busca errada para palavras comuns — real_bible_db_test "fé"/"amor" + final_review_test I1 RED→GREEN, suite 93/93
Final: Ruling: limite da busca 200→500 (kSearchLimit) — com ordem bíblica e 238 resultados de "fé", Hebreus 11:1 ficava de fora — custo: lista maior (montada sob demanda).
Final: Ruling: busca sem acento casa "fê-lo" ao buscar "fé" (poucos versículos) — é o preço de aceitar busca sem acento, desejada pelo público — custo: alguns resultados extras.
Final: fixed I2 título estoura — final_review_test I2 RED→GREEN, suite 93/93
Final: fixed I3 busca não destacava no lado a lado — final_review_test I3 (RED por compilação: ParallelView não tinha destaque) →GREEN, suite 93/93
Final: Ruling: re-grade de volta — Minor 4 (ensureVisible movendo o PageView) NÃO se reproduziu no código antigo (teste I4b passou antes da correção); a troca para ScrollController próprio (HighlightScrollView) ficou porque o destaque compartilhado precisa dela — custo: nenhum.
Final: fixed I4 "Tentar de novo" não refazia a instalação — final_review_test I4 + installer "falha na cópia não deixa .tmp" RED→GREEN, suite 93/93
Final: Ruling: mensagem própria "pouco espaço no aparelho" não feita (mantida a mensagem genérica com Tentar de novo) — custo: pessoa não sabe que o motivo é espaço.
Final: fixed I5 atribuições de licença — final_review_test I5 RED→GREEN, banco regenerado v2, suite 93/93
Final: fixed I6 som/vibração — final_review_test I6 RED→GREEN, suite 93/93
Final: Ruling: NavigationBar e Slider não têm opção de tema para enableFeedback; o clique do sistema fora do modo culto segue a configuração "sons ao tocar" do Android da pessoa — custo: clique possível ao trocar de aba se a pessoa tiver esse som ligado.
Final: fixed I7 backup + nome "Sarça" (Minor 7 promovido) — final_review_test I7 RED→GREEN, suite 93/93
Final: minor (deferred): drift grava user_version no banco copiado (gravar no db_writer; apagar -journal ao substituir)
Final: minor (deferred): rebuild do FTS antes do VACUUM (fazer depois ou usar INTEGER PRIMARY KEY)
Final: minor (deferred): biblia.version incrementada à mão (CLI deveria recusar conteúdo novo com versão igual)
Final: minor (deferred): destaque pendente reaparece se a pessoa deslizar de capítulo antes de 2 s
Final: minor (deferred): "Ir para Jo 3:99" abre sem aviso; resultado combinado mostra 18 em vez de 18-19; erro de busca aparece como "Nenhum resultado"
Final: minor (deferred): seletores do modo culto abrem no tema claro
Final: minor (deferred): no lado a lado estreito o TalkBack não diz qual tradução é qual

## Detalhes menores corrigidos (2026-11-30, a pedido do dono)
- M1: banco sai com user_version=1 (drift não escreve nele); instalador apaga -journal/-wal/-shm ao substituir — teste RED→GREEN.
- M2: verses ganhou `id INTEGER PRIMARY KEY` (FTS com content_rowid='id'), então o VACUUM não desalinha a busca — o teste de guarda já passava antes (a ordem se mantinha na prática).
- M3: a versão do banco sobe sozinha quando o hash do conteúdo muda (assets/db/biblia.hash) — testes de função pura.
- M4: trocar de capítulo limpa o destaque pendente — RED→GREEN.
- M5: aviso "Este versículo não existe nesta tradução."; resultado combinado mostra "18-19"; erro de busca com mensagem própria — RED→GREEN.
- M6: seletores do modo culto em tema escuro — RED→GREEN.
- M7: no lado a lado, o TalkBack diz a sigla ("NBV, Versículo 1…") — RED→GREEN.
- Ruling: o hash cobre só o conteúdo (traduções + versículos), não o esquema; uma mudança de esquema exige subir biblia.version à mão — custo: esquecer faz quem já instalou ficar com o esquema antigo (hoje sem efeito: v3 é a primeira com o esquema novo).
- Suíte: 105/105, analyze limpo. Banco v3, 15,6 MB.
