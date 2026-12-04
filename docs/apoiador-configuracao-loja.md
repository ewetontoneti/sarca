# Apoiador: como ligar a assinatura na loja

Este guia é para quando chegar a hora de cobrar de verdade. O app já está
pronto. Falta cadastrar os preços na loja do Google e ligar a RevenueCat, o
serviço que confere quem pagou.

> As compras só funcionam quando o app estiver publicado numa **faixa de
> teste** da Play Console (isso é feito no Plano 8, o lançamento). Antes
> disso, a tela do Apoiador mostra "Não foi possível falar com a loja agora"
> e isso é esperado.

## 1. Play Console: os produtos

Entre em **play.google.com/console** → app **Sarça** → **Monetizar** →
**Produtos**.

### Assinatura (mensal e anual)

1. **Assinaturas** → **Criar assinatura**.
   - ID do produto: `apoiador`
   - Nome: `Apoiador`
2. Dentro dela, crie **dois planos básicos**:
   - ID `mensal`: renovação automática **todo mês**, preço **R$ 4,99**.
   - ID `anual`: renovação automática **todo ano**, preço **R$ 24,99** (a Play só aceita centavos ,99 em reais).
3. Em cada plano básico, **Adicionar oferta** (feito: `teste-7-dias` e `teste-7-dias-anual`):
   - Tipo: **teste sem custo** de **7 dias**.
   - Quem pode: **novos clientes** (quem nunca assinou).
4. **Ativar** os dois planos e as duas ofertas.

### Compra única (vitalício)

1. **Produtos no app** → **Criar produto**.
   - ID do produto: `apoiador_vitalicio` (opção de compra `compra`)
   - Nome: `Apoiador vitalício`
   - Preço: **R$ 49,99** (a Play só aceita centavos ,99 em reais)
2. **Ativar**.

## 2. RevenueCat: a conferência de quem pagou

1. Crie a conta em **app.revenuecat.com** (pode usar o mesmo e-mail da Play).
2. **Criar projeto**: nome `Sarça`. Um projeto só para a família de apps.
3. **Adicionar app** → **Google Play** → pacote `app.sarca.biblia`.
4. Ligue a RevenueCat à Play com uma **conta de serviço**. A própria tela
   da RevenueCat mostra o passo a passo ("Service Account credentials"): você
   cria a conta no Google Cloud, dá acesso a ela na Play Console em
   **Usuários e permissões** e envia o arquivo `.json` para a RevenueCat.
   Pode levar até 36 horas para o Google liberar.
5. **Produtos** → importe da Play: `apoiador:mensal`, `apoiador:anual` e
   `apoiador_vitalicio`.
6. **Direitos (Entitlements)** → criar com o identificador exato `apoiador`
   → ligar os 3 produtos a ele.
7. **Ofertas (Offerings)** → a oferta `default` (marcada como atual) com 3
   pacotes:
   - **Mensal** (`$rc_monthly`) → `apoiador:mensal`
   - **Anual** (`$rc_annual`) → `apoiador:anual`
   - **Vitalício** (`$rc_lifetime`) → `apoiador_vitalicio`

## 3. A chave no GitHub

1. Na RevenueCat: **Configurações do projeto** → **Chaves de API** → copie
   a **chave pública do Android** (começa com `goog_`).
2. No GitHub: repositório `sarca` → **Settings** → **Secrets and
   variables** → **Actions** → **New repository secret**.
   - Nome: `REVENUECAT_ANDROID_KEY`
   - Valor: a chave copiada.

Pronto. Os próximos APKs já saem ligados à loja.

## Como conferir

- Com a chave e o app numa faixa de teste, abra **Eu → Assinatura → Conhecer**
  e veja os 3 preços vindos da loja.
- Coloque o seu e-mail como **testador de licença** na Play Console
  (**Configuração → Teste de licença**). Assim você assina sem ser cobrado e
  a assinatura de teste renova a cada poucos minutos.
- Cancelar: **Eu → Assinatura → Gerenciar ou cancelar** abre a página de
  assinaturas da Play.
