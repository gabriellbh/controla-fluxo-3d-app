# 007 — Tarefas

**Status:** `completed` · **Arquivada em:** 29/12/2026

[Spec](spec.md) · [Plano](plan.md) · Branch `feat/007-pricing-engine` · Um commit por tarefa

Situações: *Pendente*, *Em andamento*, *Bloqueada*, *Concluída*. Ao concluir, registrar arquivos, comandos e resultados reais abaixo da tarefa.

**Branch de origem:** `main`, depois que a 006 entrar nela, decidido pelo usuário em 28/12/2026.

## W001 — Gerador de vetores, no repositório web
**Situação:** Concluída · **Responsável:** usuário, em `../controla-fluxo-3d` · **Cobre:** RF-M007-03 · **Spec:** §6, §7 · **Plano:** §3
- **Pronto quando:** os sete arquivos `.jsonl` são gerados duas vezes com o mesmo conteúdo, o cabeçalho traz o commit e a versão das regras, os testes do web continuam verdes e o motor não mudou.
- Não é commit deste repositório.
- **Registro (28/12/2026):** feito pelo agente com autorização do usuário. `../controla-fluxo-3d/scripts/pricing-vectors.ts`, **ainda não commitado no web**. Duas gerações iguais byte a byte; 6.325 casos, 4 MB; cabeçalho com o commit `63f28d0` e a versão 1. Recusa conferida com um arquivo temporário em `src/core/`. Web: `vitest run src/core src/features/pricing`, 341 verdes; motor sem alteração.


## T001 — Aritmética com 60 dígitos
**Situação:** Concluída · **Depende de:** — · **Cobre:** RN-M007-02, RN-M007-03, CA-M007-07 · **Plano:** §2
- **Pronto quando:** há testes para mais de 60 dígitos em cada operação, para a divisão em que os dois arredondamentos mudam o resultado e para negativos; e os testes atuais passam sem alteração.
- **Commit:** `feat(core): iguala a precisão decimal ao web [T001]`
- **Registro (28/12/2026):** `lib/core/decimal_math.dart`; testes novos em `test/core/decimal_math_precision_test.dart`, com valores do `decimal.js` 10.6.0 do web. `decimal_math_test.dart` não mudou. Os 12 casos novos falharam antes da mudança. `tool/check.sh`: formato e análise limpos, 636 testes verdes. Conferência temporária, não versionada: 113.055 resultados de 20.000 pares aleatórios iguais aos do `decimal.js`.

## T002 — Tipos, precisão e validação
**Situação:** Concluída · **Depende de:** T001 e T001 da 006 · **Cobre:** RF-M007-02, RF-M007-04, RF-M007-05, RN-M007-06 · **Plano:** §4, §5
- **Pronto quando:** os casos de `validation.test.ts` do web passam, menos os dois motivos da §5 da spec, com a lista de erros na mesma ordem.
- **Commit:** `feat(pricing): cria tipos e validação do motor [T002]`
- **Registro (28/12/2026):** `lib/features/pricing/domain/` (`pricing`, `precision`, `validation`, `rules_version`) e `test/features/pricing/`. Testes escritos antes e falhando. `flutter test test/features/pricing`: 57 verdes; análise limpa. A T001 da 006 entrou pelo merge do commit `98ba8b1`, decidido pelo usuário.

## T003 — Custo do lote
**Situação:** Concluída · **Depende de:** T002 · **Cobre:** RF-M007-01, CA-M007-02 (custo) · **Plano:** §5
- **Pronto quando:** os casos de `batchCost.test.ts` passam, e o exemplo da 007 dá `10.20210526315789473684`.
- **Commit:** `feat(pricing): calcula custo do lote [T003]`
- **Registro (28/12/2026):** `batch_cost.dart` e `batch_cost_test.dart`, com os casos de `batchCost.test.ts`; o exemplo da 007 dá `10.20210526315789473684`. O teste de imutabilidade do web não foi portado (entradas são `final`). `flutter test test/features/pricing`: 79 verdes; análise limpa.

## T004 — Preço
**Situação:** Concluída · **Depende de:** T003 · **Cobre:** RF-M007-01, CA-M007-02 · **Plano:** §5
- **Pronto quando:** os casos de `price.test.ts` e `referenceExample.test.ts` passam, nos quatro cenários de preço.
- **Commit:** `feat(pricing): calcula preço mínimo e sugerido [T004]`
- **Registro (28/12/2026):** `price.dart`, `price_test.dart` e `reference_example_test.dart`, com os casos de `price.test.ts` e `referenceExample.test.ts`. O web confere texto formatado; aqui se comparam os números arredondados. Testes escritos antes e falhando. `flutter test test/features/pricing`: 134 verdes; análise limpa.

## T005 — Venda e rateio
**Situação:** Concluída · **Depende de:** T002 · **Cobre:** RF-M007-01, RN-M007-07, CA-M007-03 · **Plano:** §5
- **Pronto quando:** os casos de `sale.test.ts` e `allocate.test.ts` passam, e um empate com mais de 32 itens fica com os primeiros.
- **Commit:** `feat(pricing): calcula venda e rateio [T005]`
- **Registro (28/12/2026):** `allocate.dart`, `sale.dart`, `allocate_test.dart` e `sale_test.dart`, com os casos de `allocate.test.ts` e `sale.test.ts`; empate com 40 itens fica com os 10 primeiros. Ficaram de fora os casos `not_integer` e `not_a_number`. Testes escritos antes e falhando. `tool/check.sh`: formato e análise limpos, 813 testes verdes.

## T006 — Vetores de paridade
**Situação:** Concluída · **Depende de:** W001, T003, T004, T005 · **Cobre:** RF-M007-03, RN-M007-04, CA-M007-01, 04, 06, 08 · **Plano:** §3, §6
- Se houver diferença, corrigir o Dart. **Nunca** editar o vetor nem aceitar tolerância; suspeita de defeito no web vira pendência para o usuário.
- **Pronto quando:** todos passam; arquivo cortado e versão diferente falham; e o registro mostra qual teste falhou ao mudar 60, 40, 20 e 12.
- **Commit:** `test(pricing): confere o motor com os vetores do web [T006]`
- **Registro (28/12/2026):** `test/fixtures/pricing/` (sete arquivos), `test/features/pricing/vectors.dart` e `vectors_test.dart`. Os 6.325 vetores passaram na primeira execução, sem mudar o motor. Arquivo cortado e versão diferente falham. Mutações, uma por vez, com o grupo que falhou: 60→59/61, `arithmetic` e `precision`; 40→39/41, `precision`; 20→19/21, `precision`, `batch`, `price`, `sale`, `support` e `random`; 12→11/13, `precision`. O CA-M007-04 confere os imports do motor: só `dart:async` e `package:decimal`.

## T007 — Desempenho e validação
**Situação:** Concluída · **Depende de:** T006 · **Cobre:** CA-M007-05 e todos os outros · **Plano:** §6
- `tool/check.sh`, `graphify update .` e a medição em aparelho, em modo profile, com 200 repetições depois do aquecimento.
- **Pronto quando:** o registro traz aparelho, mediana e percentil 95; cada critério tem evidência ou está como **não verificado**; PM4 está resolvida em `architecture.md`; e o índice está em `in_validation`.
- **Commit:** `docs(sdd): registra validação da 007 [T007]`
- **Registro (28/12/2026).**
  - **Medição antes da otimização** (POCO X8 Pro, Android 17, profile, 200 repetições após 50 de aquecimento, 1 simulação + 20 canais): mediana 78,3 ms, p95 85,5 ms; segunda execução, 78,5 e 88,3 ms. **Reprovado.** Feita com id temporário `br.com.controle3d.bench`, depois desinstalado.
  - **Otimização** (plano §8): `decimal_math` passou a `BigInt` com escala (DA20). No Mac, compilado em AOT, a mediana caiu de 32 ms para 3,9 ms. Os testes atuais, os vetores, as mutações (mesmo resultado da T006) e 113.055 comparações com o `decimal.js` passaram.
  - **Medição final** (mesmo aparelho e método, três execuções): mediana 6,8, 6,7 e 6,7 ms; p95 7,5, 7,5 e 7,4 ms. **Aprovado.** O pior caso isolado chegou a 30 ms, 26 ms e 18 ms nas três execuções; a causa não foi investigada. App temporário desinstalado.
  - Para repetir: `flutter run --profile --flavor dev -t tool/pricing_benchmark.dart` (substitui o app `.dev` instalado).
  - `tool/check.sh`: formato e análise limpos, 824 testes verdes. `graphify update .` executado.

| Critério | Evidência |
| --- | --- |
| CA-M007-01 | `vectors_test.dart`, os sete grupos |
| CA-M007-02 | `price_test.dart`, `batch_cost_test.dart`, `reference_example_test.dart` |
| CA-M007-03 | `sale_test.dart` |
| CA-M007-04 | `vectors_test.dart`, conferência dos imports |
| CA-M007-05 | Medição em aparelho, 28/12/2026, POCO X8 Pro: p95 de 7,5 ms |
| CA-M007-06 | Mutações registradas na T006, repetidas depois da otimização |
| CA-M007-07 | `decimal_math_test.dart` e os testes da 004 e da 005, sem alteração, verdes |
| CA-M007-08 | `vectors_test.dart`, versão diferente |

**Conferência do arquivamento (29/12/2026).**
- `tool/check.sh`: formato e análise limpos, 824 testes verdes.
- Vetores regenerados fora dos repositórios, a partir do web em `63f28d0`: idênticos byte a byte aos de `test/fixtures/pricing/`.
- Mutações de 60, 40, 20 e 12, em uma casa para menos e para mais, numa cópia do projeto: todas fizeram `vectors_test.dart` falhar.
- CA-M007-05 **não foi medido de novo**, por não haver aparelho conectado. O usuário aceitou a medição registrada na T007.
- Ressalvas: a causa do pior caso isolado (até 30 ms) não foi investigada; o gerador de vetores segue sem commit no web.


## Cobertura

| Requisito | Tarefas |
| --- | --- |
| RF-M007-01 | T003, T004, T005 |
| RF-M007-02 | T002 |
| RF-M007-03 | W001, T006 |
| RF-M007-04, 05 | T002 |
| RN-M007-05 | revisão nas specs M008 a M013 |
| RN-M007-06, na tela | M009, M010 |
