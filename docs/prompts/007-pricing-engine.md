# M007 — Motor de cálculo em Dart

**Depende de:** M001. **Web:** 007 e o cálculo da venda da 011. **Decisões:** DM5, DM6.

## Objetivo

Ter em Dart o mesmo motor do web, com resultados idênticos, para custo, preço, venda e rateio.

**Por que importa:** o banco confere somas, mas não refaz fórmulas (D54, D70). Uma diferença entre os motores seria gravada sem erro, e o mesmo cadastro daria preços diferentes no computador e no celular.

## Referência

O código do web é a especificação executável: `src/core/decimalMath.ts` e `src/features/pricing/domain/`. As regras são RN-007-01 a RN-007-41 e RN-011-01 a RN-011-15.

| Função do web | O que faz |
| --- | --- |
| `calculateBatchCost` | Componentes, total, custo unitário, energia e indicadores |
| `quotePrice` | Preço mínimo e sugerido |
| `evaluatePrice` | Taxas, lucro e margem de um preço qualquer |
| `evaluateSale` | Totais da venda e rateio por item |
| `allocate` | Rateio pelos maiores restos |
| `materialRowCost`, `perPiece`, `perBatch`, `componentShare`, `effectiveMargin`, `discountShare` | Valores de apoio exibidos |

## Requisitos funcionais

- **RF-M007-01** — Portar todas as funções acima, com as mesmas entradas, saídas, erros e limites.
- **RF-M007-02** — Devolver resultado ou a lista completa de erros, com campo e motivo, sem exceção e sem texto de tela.
- **RF-M007-03** — Conferir o motor com **vetores de paridade**: arquivo JSON com entradas e saídas geradas pelo motor web, versionado no aplicativo com a versão das regras e o commit de origem.
- **RF-M007-04** — Registrar `PRICING_RULES_VERSION` igual à do web em cada retrato.

## Regras

- **RN-M007-01** — A precisão segue a D51: divisões com 40 casas; resíduo limpo em 20; preço limpo em 12 antes de ir a centavos. Trocar a ordem das operações muda dígitos e é proibido, mesmo que a conta pareça equivalente.
- **RN-M007-02** — Arredondamento de meio para cima, igual ao `ROUND_HALF_UP`. O preço mínimo sobe sempre.
- **RN-M007-03** — Divisão que gere fração exata em Dart é convertida para a mesma escala do web na mesma etapa.
- **RN-M007-04** — O teste compara **texto com texto**, sem tolerância.
- **RN-M007-05** — Nenhuma tela ou feature refaz essas contas.
- **RN-M007-06** — Simulação ou produto salvo com versão das regras **mais nova** que a do aplicativo pode ser consultado, mas não editado nem recalculado. A tela pede para atualizar o aplicativo.

## Conteúdo dos vetores

Exemplo de referência da 007, nos quatro cenários de preço; exemplo de referência da 011; markup e margem de 0%; reserva de 0% e 99,99%; taxas somando 99,99%; dízimas; valores no limite de cada coluna; rateio com empate, base zero e 100 itens; desconto de 100%; prejuízo menor que um centavo; todos os motivos de erro; e pelo menos 5.000 casos aleatórios com semente fixa.

## Critérios de aceite

- **CA-M007-01** — Todos os vetores passam, dígito a dígito (PM4).
- **CA-M007-02** — O exemplo da 007 dá custo unitário de `10.20210526315789473684`, mínimo de 17,76 e sugerido de 28,40.
- **CA-M007-03** — O exemplo da 011 dá lucro de 21,22, 4,67 e 25,89.
- **CA-M007-04** — O motor é testado sem Flutter e sem rede.
- **CA-M007-05** — O cálculo completo de uma simulação e a comparação de 20 canais cabem em um quadro de animação (16 ms) em aparelho intermediário.
- **CA-M007-06** — Alterar uma casa de precisão no código faz o teste falhar.

## Trabalho no repositório web

Um script que gera os vetores a partir do motor atual, sem mudar o motor. É pré-requisito desta spec e precisa de tarefa própria lá.

## Pontos a confirmar

Nenhum.
