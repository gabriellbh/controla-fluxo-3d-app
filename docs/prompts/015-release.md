# M015 — Distribuição por teste interno

**Depende de:** todas as specs da versão. **Web:** sem equivalente. **Decisões:** DM9, DM13.

## Objetivo

Entregar o aplicativo às pessoas que usam o sistema e atualizá-lo com segurança, sem publicação aberta nas lojas.

## Escopo

**Inclui:** assinatura, TestFlight, canal interno do Google Play, versão mínima e documentação.

**Não inclui:** publicação aberta, fichas e capturas de loja, divulgação e atualização de código fora das lojas.

## Requisitos funcionais

- **RF-M015-01** — Gerar os pacotes assinados de iOS e Android pelo GitHub Actions (DM16), a partir de uma etiqueta de versão. Chaves de assinatura ficam só nos segredos dele, com cópia segura fora.
- **RF-M015-02** — Enviar os pacotes aos **testadores internos** do TestFlight e ao canal de **teste interno** do Google Play.
- **RF-M015-03** — Mostrar em "Mais" a versão, o número do build e o ambiente, quando não for produção.
- **RF-M015-04** — Bloquear versões do aplicativo incompatíveis com o banco, com a orientação de atualizar pelo TestFlight ou pelo Google Play.
- **RF-M015-05** — Documentar como incluir e remover um testador, instalar, gerar versão, atualizar e voltar à versão anterior.
- **RF-M015-06** — Preencher as declarações que os dois consoles exigirem para o teste interno, com os dados tratados: e-mail, nome, dados de negócio e fotos.

## Regras

- **RN-M015-01** — Banco primeiro, aplicativo depois: a mudança no banco precisa funcionar com a versão já instalada.
- **RN-M015-02** — O relatório de falhas, se houver, não leva dados de negócio, e-mail nem telas.
- **RN-M015-03** — Ser testador não dá acesso ao sistema: a conta continua criada pelo CLI. Quem sai precisa ser removido dos dois lugares.
- **RN-M015-04** — Builds do TestFlight **expiram**. Uma nova versão é enviada antes do prazo, mesmo sem mudança, e a documentação traz a rotina.

## Critérios de aceite

- **CA-M015-01** — Uma etiqueta gera e envia os dois pacotes, sem passo manual de assinatura.
- **CA-M015-02** — Atualizar sobre a versão anterior mantém a sessão e o rascunho.
- **CA-M015-03** — Uma versão abaixo da mínima mostra a tela de atualização e não grava nada.
- **CA-M015-04** — Os fluxos de login, simulação, produto com foto e venda passam em um iPhone e em um Android reais, instalados pelo teste interno.
- **CA-M015-05** — O pacote de produção não contém a galeria de componentes nem endereço de desenvolvimento.

## Herdado da 002

Adiado pelo usuário em 28/12/2026 e **não verificado**. Entra nesta spec quando ela for planejada:

- **CA-M002-07** — Reinstalar no iOS pede login, conferido em um iPhone real (PM3, com a sessão segura após fechar e após reinstalar). A regra é a RN-M002-04.

## Pontos a confirmar

- **Contas pagas:** o TestFlight exige o Apple Developer Program, e o canal interno, uma conta no Google Play Console. Confirmar qual conta será a dona do aplicativo.
- **Versão mínima:** exige um valor consultável no Supabase, logo uma migration no repositório web. **Proposta:** criar lá uma função de leitura simples, antes da primeira distribuição.
- Limites de testadores, prazo de expiração e exigências dos consoles mudam. Conferir os vigentes ao planejar.
