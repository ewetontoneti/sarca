# A chave do Sarça

O Sarça é "assinado" com uma chave. É ela que prova ao Google que uma
atualização veio de você. **Se a chave se perder, não dá mais para enviar
atualizações do app para a loja** (a Play até deixa trocar, mas exige pedido
ao suporte e demora).

## Onde ela está

- No notebook: `C:\appbiblia\chave\` (essa pasta **não** vai para o GitHub).
  - `sarca-upload.jks`: o arquivo da chave.
  - `key.properties`: a senha da chave.
- Nos segredos do GitHub (repositório `sarca` → Settings → Secrets):
  `SARCA_KEYSTORE_B64`, `SARCA_KEYSTORE_PASSWORD`, `SARCA_KEY_ALIAS` e
  `SARCA_KEY_PASSWORD`. É de lá que o GitHub tira a chave para montar o app.

## O que você precisa fazer (uma vez)

Copie a pasta `C:\appbiblia\chave\` inteira para um lugar seguro **fora do
notebook**: o seu Google Drive pessoal ou um pen drive guardado. Se o notebook
quebrar, é essa cópia que salva o app.

## A impressão digital (pública, pode mostrar)

O Google usa a "impressão digital" da chave para liberar o "Entrar com o
Google". Ela não é segredo.

- SHA-1: `42:57:90:15:19:DA:F9:19:27:47:32:DC:16:07:2C:CC:4F:A1:51:3D`
- SHA-256: `EF:93:D8:D7:46:20:2B:F8:FE:D3:AE:35:8D:F7:4D:AA:AE:3A:3D:C1:39:74:D7:D9:AA:33:B7:93:73:D6:8C:CD`

Quando o app entrar na Play, o Google cria uma segunda chave, só dele, para a
versão baixada da loja. A impressão digital dessa outra chave aparece na Play
Console (Configuração → Integridade do app) e também precisa ser cadastrada no
Google Cloud. Isso é feito no Plano 8.
