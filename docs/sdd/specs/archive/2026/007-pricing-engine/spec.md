# 007 — Motor de cálculo em Dart

**Status:** `completed` · **Arquivada em:** 29/12/2026 · **Aprovada em:** 28/12/2026 · **Depende de:** 001 e T001 da 006 (forma da taxa fixa) · **Entrada:** [M007](../../../../../prompts/007-pricing-engine.md) · **Web:** [007](../../../../../web/sdd/specs/archive/2026/007-pricing-engine/spec.md) e cálculo da [011](../../../../../web/sdd/specs/archive/2026/011-sales/spec.md)

## 1. Objetivo

Ter em Dart o mesmo motor do web, com resultados idênticos em todos os dígitos, para custo, preço, venda e rateio. O banco confere somas, mas não refaz as contas: uma diferença entre os motores seria gravada sem erro.

## 2. Escopo

**Inclui:** as funções do motor, a versão das regras, os vetores de paridade e a igualdade da aritmética de `core/`.

**Não inclui**

| Item | Onde fica |
| --- | --- |
| Telas, mensagens de erro e escolha dos valores (sugestão de potência, manutenção que vale) | M008 |
| Bloqueio de edição por versão mais nova, na tela | M009 e M010; aqui, só a regra |
| Uso do cálculo de venda | M011 |
| Script que gera os vetores | repositório web (§7) |

Não há tela, rota nem acesso ao banco.

## 3. Requisitos funcionais

- **RF-M007-01** — Portar, com as mesmas entradas, saídas, erros e limites:

| Função | O que faz |
| --- | --- |
| `calculateBatchCost` | componentes com participação, total, custo unitário, energia, custo por grama e por hora |
| `quotePrice` | preço mínimo e sugerido |
| `evaluatePrice` | taxas, lucro e margem de um preço qualquer |
| `evaluateSale` | totais da venda e rateio por item |
| `allocate` | rateio pelos maiores restos |
| `materialRowCost`, `perPiece`, `perBatch`, `componentShare`, `effectiveMargin`, `discountShare` | valores de apoio exibidos |

- **RF-M007-02** — Devolver o resultado ou a lista completa de erros, com campo e motivo, na mesma ordem do web, sem exceção e sem texto de tela.
- **RF-M007-03** — Conferir o motor com vetores gerados pelo motor web, versionados com a versão das regras e o commit de origem.
- **RF-M007-04** — Expor `pricingRulesVersion`, igual à do web (hoje, 1).
- **RF-M007-05** — Dizer se um registro salvo com certa versão das regras pode ser recalculado neste aplicativo (RN-M007-06).

## 4. Regras

Valem RN-007-01 a RN-007-41 e RN-011-01 a RN-011-15. Próprias:

- **RN-M007-01** — Divisões com 40 casas; resíduo limpo em 20; preço limpo em 12 antes de ir a centavos. A ordem das operações é a do web, mesmo onde outra parecer equivalente.
- **RN-M007-02** — Arredondamento de meio para longe do zero, como o `ROUND_HALF_UP`. O preço mínimo sobe sempre.
- **RN-M007-03** — O `decimal.js` do web guarda **60 dígitos significativos** por operação, e o Dart é exato. As operações de `core/decimal_math.dart` passam a arredondar para os mesmos 60 dígitos.
- **RN-M007-04** — O teste compara texto com texto, sem tolerância.
- **RN-M007-05** — Nenhuma tela ou feature refaz essas contas.
- **RN-M007-06** — Registro salvo com versão das regras **maior** que a do aplicativo pode ser consultado, mas não editado nem recalculado.
- **RN-M007-07** — No rateio, empate de fração fica com o primeiro item. A ordem é garantida pela posição, porque a ordenação do Dart não preserva a ordem de iguais.

## 5. Diferença de tipos

Em Dart, peças, minutos e quantidades são `int`, e decimais são `Decimal`, que só existe se o texto for válido. Assim, `not_a_number` e `not_integer` não podem ocorrer no motor. No web também não chegam a ele pela tela: um campo inválido vira "não informado", e a mensagem é a do campo (008 do web, plano §6). Ver o ponto 1 da §9.

## 6. Conteúdo dos vetores

| Grupo | Casos |
| --- | --- |
| Aritmética | as funções de `decimalMath`, com valores acima de 60 dígitos, negativos, meio exato e resultado zero |
| Precisão | `divide`, `clean` e `cleanPrice`, chamadas diretamente |
| Lote e preço | exemplo da 007 nos quatro cenários; markup e margem de 0%; reserva de 0% e 99,99%; taxas somando 99,99%; dízimas; cada coluna no limite |
| Venda e rateio | exemplo da 011; empate; base zero; 100 itens; desconto de 100%; prejuízo menor que um centavo |
| Erros | cada motivo da §5 em cada campo possível, e vários juntos |
| Apoio | as seis funções auxiliares |
| Aleatórios | ao menos 5.000, com semente fixa, entre lote, preço e venda |

O grupo **Precisão** existe porque uma casa a menos na divisão some na limpeza em 20 casas: só pelo resultado final, o CA-M007-06 não seria provado.

## 7. Trabalho no repositório web

Pré-requisito dos critérios 01 e 06, a executar lá, sem mudar o motor:

- um script que importa o motor atual e grava os arquivos da §3 do plano;
- recusa rodar com alterações não commitadas em `src/core/` ou `src/features/pricing/`, para o commit registrado ser o verdadeiro;
- mesma semente, mesmo arquivo, byte a byte.

Quando o web aumentar `PRICING_RULES_VERSION`, os vetores são gerados de novo e copiados para cá, antes da versão nova do aplicativo.

## 8. Critérios de aceite

- **CA-M007-01** — Todos os vetores passam, dígito a dígito (PM4).
- **CA-M007-02** — O exemplo da 007 dá custo unitário de `10.20210526315789473684`, mínimo de 17,76 e sugerido de 28,40.
- **CA-M007-03** — O exemplo da 011 dá lucro de 21,22, 4,67 e 25,89.
- **CA-M007-04** — O motor é testado sem Flutter e sem rede.
- **CA-M007-05** — O cálculo de uma simulação e a comparação de 20 canais cabem em 16 ms em aparelho intermediário, em modo profile.
- **CA-M007-06** — Mudar 60, 40, 20 ou 12 em uma casa faz algum teste falhar.
- **CA-M007-07** — Os testes de `decimal_math` e das specs 004 e 005 continuam passando sem alteração.
- **CA-M007-08** — O teste falha se a versão das regras dos vetores for diferente da do aplicativo.

## 9. Pontos confirmados em 28/12/2026

1. **Motivos impossíveis em Dart.** `not_a_number` e `not_integer` não são portados; o gerador não produz esses casos (§5).
2. **60 dígitos em `core/`.** Muda `decimal_math.dart`, sem uma aritmética só do motor. Os valores das telas da 004 e da 005 não chegam perto desse tamanho.

Não há pendência de requisito.
