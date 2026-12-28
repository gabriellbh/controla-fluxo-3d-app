# 005 — Tarefas

**Status:** `completed` · **Arquivada em:** 28/12/2026

[Spec](spec.md) · [Plano](plan.md) · Branch `feat/005-materials` · Um commit por tarefa

Situações: *Pendente*, *Em andamento*, *Bloqueada*, *Concluída*. Ao concluir, registrar arquivos, comandos e resultados reais abaixo da tarefa.

## T001 — Domínio e contas
**Situação:** Concluída · **Depende de:** 003 · **Cobre:** RN-M005-01, RN-M005-02, CA-M005-02 · **Plano:** §2
- **Pronto quando:** os casos de `rollRules.test.ts` do web passam, 750 g devolvem exatamente 100, e título e identificação têm teste com partes vazias.

**Registro:** arquivos: `lib/features/materials/domain/`, `core/records.dart` (`RecordInfo` e `RecordTarget`; o plano citava `RecordInfo` como já existente), `core/page_result.dart` (`ListFilters` e `ListQuery`, para o domínio não depender de `shared/`), `test/features/materials/roll_rules_test.dart`. `tool/check.sh`: 517 testes verdes, análise limpa. Desvio: a branch `feat/005-materials` partiu de `feat/003-app-shell-ui`, porque `develop` ainda não tem as specs 002 e 003.

## T002 — Dados dos tipos
**Situação:** Concluída · **Depende de:** T001 · **Cobre:** RF-M005-06, PM7 · **Plano:** §3, §4
- **Pronto quando:** o contrato cobre listar com contagem, criar, renomear sem mudar a data do custo, nome repetido e exclusão recusada. O resultado da PM7 está em `architecture.md`.

**Registro:** arquivos: `materials/data/material_type_*`, `infrastructure/supabase/record_access.dart` (tradução de erros, sessão expirada e conferência de zero linhas, comum aos cadastros), `test/contract/contract_client.dart` e `material_type_contract_test.dart`. Contrato: 6 verdes no Supabase local. PM7 resolvida.

## T003 — Dados dos rolos
**Situação:** Concluída · **Depende de:** T002 · **Cobre:** RF-M005-02, CA-M005-03, CA-M005-05 · **Plano:** §3, §4
- **Pronto quando:** o contrato cobre cada filtro e ordem, sem data no fim, conflito, tipo inexistente, rolo em uso e a cópia `133.333333`.

**Registro:** arquivos: `materials/data/roll_*`, `test/contract/roll_contract_test.dart`, `contract_client.dart` (`createSimulation`, para o caso em uso). `flutter test --tags contract`: 23 verdes no Supabase local, com todos os filtros e ordens, conflito, inexistente, tipo inexistente, em uso e `133.333333`.

## T004 — Tipos: lista, detalhe e formulário
**Situação:** Concluída · **Depende de:** T002 · **Cobre:** RF-M005-01, RF-M005-06, RF-M005-09 · **Plano:** §5
- Entrada "Materiais" em `appAreas`.
- **Pronto quando:** há teste de widget para lista, detalhe, vazio, nome repetido, equivalência por grama e exclusão recusada.

**Registro:** arquivos: `materials/presentation/` (área, página das duas visões, lista, formulário e detalhe de tipo, linha de rolo), `shared/forms/form_loader.dart`, `shared/format/authorship.dart`, `DecimalFieldController.minDecimals`, injeção e `appAreas`. `tool/check.sh`: 530 verdes. Desvio: a visão Tipos fica no endereço `/materials?view=types` (`/materials/types` redireciona), para alternar sem empilhar e sem perder o estado; as telas de um tipo continuam em `/materials/types/…`. A visão Rolos entra na T005.

## T005 — Lista de rolos e filtros
**Situação:** Concluída · **Depende de:** T003, T004 · **Cobre:** RF-M005-01, RF-M005-02 · **Plano:** §5
- **Pronto quando:** os testes cobrem busca, contagem de filtros, limpar, filtro de tipo indisponível, arquivado e as duas formas da data.

**Registro:** arquivos: `presentation/rolls/roll_list.dart`, `roll_filter_sheet.dart`, `materials_page.dart`, `filter_sheet.dart` (rótulo "Ver rolos"). `tool/check.sh` verde. "Ver todos os rolos" abre a lista com o tipo e situação "Todos", como os rolos recentes do detalhe.

## T006 — Formulário do rolo
**Situação:** Concluída · **Depende de:** T003, T005 · **Cobre:** RF-M005-03, RF-M005-08, CA-M005-01, 06, 07 · **Plano:** §5
- **Pronto quando:** os três custos mudam a cada tecla, cada mensagem da §6 da spec aparece no campo certo, e duplicar abre sem data.

**Registro:** arquivos: `presentation/rolls/roll_form_page.dart`, `roll_form_values.dart` (validação e custos, puros), `type_picker_sheet.dart`, `shared/forms/field_pair.dart`; `RecordFormScaffold.summary` e `CfSummaryBar.note`. O resumo ocupa no máximo 30% da altura e rola, o que evita o estouro com teclado e fonte em 200%. `tool/check.sh` verde. O anúncio do leitor de tela após 1 s está provado em widget; a conferência em aparelho fica para a T009.

## T007 — Escolher e criar tipo no rolo
**Situação:** Concluída · **Depende de:** T006 · **Cobre:** RF-M005-04, CA-M005-04 · **Plano:** §4, §5
- **Pronto quando:** o tipo criado já vem escolhido, e o tipo excluído por outra pessoa mostra a mensagem e mantém todo o digitado.

**Registro:** arquivos: `presentation/rolls/type_picker_sheet.dart` (escolha e criação na mesma folha), `roll_form_page.dart` (tipo excluído mantém o digitado e relê as opções). `tool/check.sh`: 554 verdes.

## T008 — Detalhe do rolo e ações
**Situação:** Concluída · **Depende de:** T006 · **Cobre:** RF-M005-05, RF-M005-07, CA-M005-05 · **Plano:** §4, §5
- **Pronto quando:** os testes cobrem arquivar, reativar, excluir, recusa com e sem "Arquivar rolo", custo padrão com e sem valor atual, já igual e com conflito.

**Registro:** arquivos: `presentation/rolls/roll_detail_page.dart`, `roll_detail_cubit.dart`, `shared/forms/record_action.dart` (uma ação por vez), `in_use_dialog.dart`, `RecordDetailScaffold.titleOf`. `tool/check.sh` verde.

## T009 — Validação
**Situação:** Concluída · **Depende de:** T001 a T008 · **Cobre:** CA-M005-08, CA-M003-03, 04, 06, 07
- Nos dois sistemas, com o web aberto no mesmo banco local: conferência cruzada, conflito nas duas ordens, modo avião, cadastro só com o leitor de tela e 360 px com fonte em 200%.
- **Pronto quando:** cada critério tem evidência com data e aparelho ou está como **não verificado**, a tabela da §10 da spec 003 foi atualizada, se ela ainda estiver ativa, e o índice está em `in_validation`.

**Registro (28/12/2026):** validação automatizada feita; as verificações em aparelho **não foram feitas** (nenhum aparelho ou emulador conectado). `tool/check.sh` e `flutter test --tags contract` (Supabase local) verdes.

| Critério | Evidência | Situação |
| --- | --- | --- |
| CA-M005-01 | `roll_rules_test.dart`, `roll_form_test.dart` | verificado por teste |
| CA-M005-02 | `roll_rules_test.dart`, `roll_form_test.dart` | verificado por teste |
| CA-M005-03 | `roll_rules_test.dart`, `roll_contract_test.dart` (`133.333333`) | verificado; abrir no web **não verificado** |
| CA-M005-04 | `type_picker_test.dart`, `roll_contract_test.dart` | verificado por teste |
| CA-M005-05 | `roll_detail_test.dart`, `roll_contract_test.dart` | verificado por teste |
| CA-M005-06 | `roll_form_test.dart`, `roll_detail_test.dart` | verificado por teste |
| CA-M005-07 | `roll_form_test.dart` (relógio fixo, dia de São Paulo) | verificado por teste; aparelho em outro fuso **não verificado** |
| CA-M005-08 | contrato de gravação e leitura de rolos e tipos | **não verificado** com o web aberto |
| CA-M003-03 | `roll_contract_test.dart`, `material_type_contract_test.dart`, `roll_form_test.dart` | conflito verificado por teste; as duas ordens com o web **não verificadas** |
| CA-M003-04 | `roll_detail_test.dart`, `type_picker_test.dart`, `material_types_test.dart` | falha simulada; modo avião **não verificado** |
| CA-M003-06 | `materials_accessibility_test.dart` | ações de semântica; VoiceOver e TalkBack **não verificados** |
| CA-M003-07 | testes em 360 px com fonte em 200% em cada tela | verificado por teste; aparelho **não verificado** |

A spec 003 já está arquivada; a tabela da §10 dela não foi alterada.

**Fechamento (28/12/2026):** a tabela e o parágrafo acima são o retrato anterior aos testes manuais.

- **Confirmado pelo usuário em 28/12/2026**, no arquivamento: "Fiz todos, passaram", sobre CA-M005-08 e CA-M005-03 (abrir no web), CA-M003-03 (conflito nas duas ordens com o web), CA-M003-04 (modo avião), CA-M003-06 (VoiceOver/TalkBack), CA-M003-07 (360 px com fonte em 200% no aparelho) e CA-M005-07 (aparelho em outro fuso). Aparelhos, versões e data de execução **não foram informados**. O agente não presenciou esses testes.
- **Reexecutado em 28/12/2026**, no commit `10c6758`: `tool/check.sh` (formato, análise e 567 testes verdes) e `flutter test --tags contract` (23 verdes, Supabase local).
