# Tarefas — 007

**Status final:** `completed` · **Concluída e arquivada em:** 24/12/2026, depois da reexecução das validações pelo `spec-react-archive`.

**Validação do arquivamento (24/12/2026):** `format:check`, `lint`, `typecheck` e `build` sem falhas; `test` 1233/1233, dos quais 298 em `features/pricing` e `core`. Nenhum teste desabilitado em `src/`.

**Ressalvas**

- pgTAP, Playwright e testes Docker não foram executados: a spec não altera banco, telas, dependências nem imagem.
- Nenhuma tela usa o motor até a 008; a prova é só por testes unitários.
- O plano §1 e §2 não cita `precision.ts` nem a limpeza do preço em 12 casas. Os desvios estão nas evidências da T002 e da T003, e a D51 está atualizada.

Um commit por tarefa, na branch `feat/007-pricing-engine`, criada a partir do estado em que a 006 foi arquivada. Status possíveis: Pendente, Em andamento, Bloqueada e Concluída. Registre em cada tarefa os arquivos alterados, os comandos executados e os resultados.

Toda tarefa termina com `lint`, `typecheck`, `format:check` e `test` sem falhas. Não há migration nem dependência nova.

## T001 — Completa a aritmética decimal

- **Status:** Concluída
- **Objetivo:** Subtrair, arredondar e reconhecer decimais sem espalhar o `decimal.js`.
- **Referências:** RN-007-01 a RN-007-04, RN-007-29; plan §2 e §7
- **Dependências:** nenhuma
- **Arquivos:** `src/core/decimal.ts`, `src/core/decimalMath.ts` e testes, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`
- **Conclusão:**
  - As funções existentes e seus testes não mudam.
  - D50 a D52 registradas.
  - Status da 007 alterado para `in_progress` no índice.
- **Testes:** Unitários de `isDecimal` com inteiro, fração, negativo, vazio, `NaN`, `Infinity` e `1e5`; subtração exata; arredondar 0,005 e 0,00499; subir 17,7501 e manter 17,75; negativos; zero sem sinal.
- **Commit:** `feat(core): completa a aritmética decimal [T001]`
- **Evidência (24/12/2026):**
  - Arquivos: `src/core/decimal.ts`, `src/core/decimalMath.ts` e testes; `architecture.md` (D50 a D52); `index.md`.
  - Red: `vitest run src/core` com 34 falhas por funções inexistentes. Green: 139 testes em `src/core`.
  - `lint`, `typecheck`, `format:check` e `test` (1074 testes) sem falhas.

## T002 — Calcula o custo do lote

- **Status:** Concluída
- **Objetivo:** Saber quanto custa uma impressão, com cada componente, ou tudo o que impede o cálculo.
- **Referências:** RF-007-01, RF-007-02, RF-007-05, RN-007-02, RN-007-06 a RN-007-20, RN-007-29 a RN-007-33, RN-007-35, RN-007-36, RN-007-39, RN-007-40; plan §1 a §6
- **Dependências:** T001
- **Arquivos:** `src/features/pricing/domain/entities.ts`, `src/features/pricing/domain/validation.ts`, `src/features/pricing/domain/batchCost.ts` e testes
- **Conclusão:**
  - Entrada inválida devolve só erros, sem resultado parcial.
  - Nenhum arquivo importa React, Supabase ou código de tela.
- **Testes:** Unitários de cada componente isolado; CA-007-02 a CA-007-05, CA-007-07 e CA-007-13 a CA-007-15; cada linha da tabela do plano §5 que trata do lote; cada zero aceito; custo por grama e por hora; participações somando 100 e não aplicáveis com total zero; entrada congelada continua igual.
- **Commit:** `feat(pricing): calcula o custo do lote [T002]`
- **Evidência (24/12/2026):**
  - Arquivos: `entities.ts`, `validation.ts`, `batchCost.ts`, `precision.ts` e testes de validação e custo.
  - Desvio do plano §1: `precision.ts` concentra as 40 casas e a limpeza do resíduo (D51), usadas por `batchCost` e `price`.
  - Red: os dois arquivos de teste falharam por módulo inexistente. Green: 92 testes em `features/pricing`, em ambiente `node`.
  - `lint`, `typecheck`, `format:check` e `test` sem falhas.

## T003 — Calcula e avalia preços

- **Status:** Concluída
- **Objetivo:** Saber por quanto vender e o que sobra em qualquer preço.
- **Referências:** RF-007-03 a RF-007-06, RN-007-03 a RN-007-05, RN-007-21 a RN-007-35, RN-007-37 a RN-007-41; plan §2 a §6
- **Dependências:** T002
- **Arquivos:** `src/features/pricing/domain/entities.ts`, `src/features/pricing/domain/validation.ts`, `src/features/pricing/domain/price.ts` e testes
- **Conclusão:** O preço sugerido e o digitado passam pela mesma conta de taxas e lucro.
- **Testes:** Unitários de CA-007-06, CA-007-10 (com e sem taxas), CA-007-11, CA-007-12 e CA-007-16; caso das três parcelas de 2/3 (plan §6); taxa por unidade e por pedido, com unidades vazias, 1 e 2; markup acima de 100%; soma de 99,99 aceita e de 100 recusada, com e sem margem; taxa fixa sem forma; percentual do modo não escolhido ignorado; preço com três casas, zero, vazio e negativo; cada linha da tabela do plano §5 que trata da venda.
- **Commit:** `feat(pricing): calcula e avalia preços [T003]`
- **Evidência (24/12/2026):**
  - Arquivos: `entities.ts`, `validation.ts`, `price.ts`, `precision.ts`, `price.test.ts`; `architecture.md` (D51).
  - Desvio do plano §2: o preço é limpo em 12 casas, não em 20, antes de ir a centavos. Com custo 2/3, taxa por pedido 1/3 e comissão de 50%, a versão de 20 casas devolvia mínimo de R$ 2,01 em vez de R$ 2,00. O caso está em `price.test.ts` (RN-007-35).
  - Green: 142 testes em `features/pricing`. `lint`, `typecheck`, `format:check` e `test` sem falhas.

## T004 — Valida o motor com o exemplo de referência

- **Status:** Concluída
- **Objetivo:** Provar o cálculo do lote ao preço e deixar as regras para as próximas specs.
- **Referências:** CA-007-01, CA-007-08, CA-007-09, RF-007-06, RN-007-28, RN-007-41, RNF-007-01 a RNF-007-03; spec §7; plan §6
- **Dependências:** T003
- **Arquivos:** `src/features/pricing/domain/referenceExample.test.ts`, `docs/sdd/constitution.md`, `docs/sdd/index.md`
- **Conclusão:**
  - Todos os valores das duas tabelas e do caso por pedido são conferidos, na forma exibida; os valores exatos, até 6 casas.
  - A constituição diz que custo, preço, taxas e lucro vêm só de `features/pricing/domain`.
  - Cada critério de aceite tem um teste que cita o seu ID.
  - Status da 007 alterado para `in_validation` no índice.
- **Testes:** Exemplo de referência completo; o mesmo lote em dois canais com embalagens diferentes; condições de venda inválidas com custo ainda disponível; mudança de taxas sem efeito no custo. Também `build` sem falhas.
- **Commit:** `test(pricing): valida o motor com o exemplo de referência [T004]`
- **Evidência (24/12/2026):**
  - Arquivos: `referenceExample.test.ts`, `constitution.md` (§3), `index.md`.
  - Os 17 testes do exemplo passaram de primeira: validam o código das T002 e T003, sem fase Red.
  - `lint`, `typecheck`, `format:check`, `test` (97 arquivos, 1233 testes) e `build` sem falhas.
  - CA-007-01 a CA-007-16 têm ao menos um teste que cita o ID.
  - Não rodados: pgTAP, Playwright e testes Docker. Nada mudou no banco, nas telas nem na imagem.

## Rastreabilidade

| Requisito | Tarefas | Requisito | Tarefas |
| --- | --- | --- | --- |
| RF-007-01, RF-007-02 | T002, T004 | RN-007-29 | T001 a T003 |
| RF-007-03, RF-007-04 | T003, T004 | RN-007-30 a RN-007-33 | T002, T003 |
| RF-007-05 | T002, T003 | RN-007-34 | T003 |
| RF-007-06 | T003, T004 | RN-007-35 | T002, T003 |
| RN-007-01 | T001 a T003 | RN-007-36 | T002 |
| RN-007-02 | T001, T002 | RN-007-37, RN-007-38 | T003 |
| RN-007-03, RN-007-04 | T001, T003 | RN-007-39, RN-007-40 | T002, T003 |
| RN-007-05 | T003 | RN-007-41 | T003, T004 |
| RN-007-06 a RN-007-20 | T002, T004 | RNF-007-01 a RNF-007-03 | T002 a T004 |
| RN-007-21 a RN-007-28 | T003, T004 | | |

| Critério | Tarefas | Critério | Tarefas |
| --- | --- | --- | --- |
| CA-007-01 | T004 | CA-007-09 | T002 a T004 |
| CA-007-02 a CA-007-05 | T002 | CA-007-10 a CA-007-12 | T003 |
| CA-007-06 | T003 | CA-007-13 a CA-007-15 | T002 |
| CA-007-07 | T002 | CA-007-16 | T002, T003 |
| CA-007-08 | T002 a T004 | | |

RN-007-19 (aquecimento) não tem código próprio: é provada pela ausência de um componente à parte.
