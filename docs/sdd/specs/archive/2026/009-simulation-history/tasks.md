# 009 — Tarefas

**Status:** `completed` · **Arquivada em:** 29/12/2026

[Spec](spec.md) · [Plano](plan.md) · Branch `feat/009-simulation-history` · Um commit por tarefa

Situações: *Pendente*, *Em andamento*, *Bloqueada*, *Concluída*. Ao concluir, registrar arquivos, comandos e resultados reais abaixo da tarefa.

**Branch de origem:** `main`, depois que a 008 entrar nela, decidido pelo usuário em 28/12/2026.

**Só começa** com a 008 concluída.

**Desvio de 29/12/2026:** o usuário pediu para executar a 009 em seguida à 008, que está em `in_validation`. A branch saiu de `feat/008-simulation`, e não de `main`. Entra em `main` só depois da 008.

## T001 — Camada de valores salvos
**Situação:** Concluída · **Depende de:** — · **Cobre:** RN-009-01 a 12, 17, CA-M009-02, 03, 08, 09 · **Plano:** §3
- `saved_values.dart`, `keep_saved_result.dart` e as mudanças em `simulate`, `snapshot` e `compareChannels`.
- **Pronto quando:** os casos do web passam, e os testes da 008 também, sem mudança de verificação.
- **Commit:** `feat(simulations): cria camada de valores salvos [T001]`
- **Resultado (29/12/2026):** `tool/check.sh` verde. Os casos de `savedValues.test.ts` e `keepSavedResult.test.ts` do web passam. `MaterialDraft` ganhou `savedLine`; os testes da 008 só mudaram a montagem das linhas, sem mudar verificações. `Calculation.kept` guarda o retrato de custo, e não o registro inteiro.
- **Arquivos:** `lib/features/simulations/domain/{saved_values,keep_saved_result,simulation,simulate,compare_channels,snapshot,initial_draft}.dart`, `test/features/simulations/saved_values_test.dart`.

## T002 — Plano de atualização
**Situação:** Concluída · **Depende de:** T001 · **Cobre:** RN-009-18 a 21, CA-M009-03, 10, 11 · **Plano:** §3
- **Pronto quando:** os casos do web passam para cada parâmetro, ajustado, sem valor atual e com substitutos.
- **Commit:** `feat(simulations): calcula atualização de parâmetros [T002]`
- **Resultado (29/12/2026):** `tool/check.sh` verde. Os casos de `parameterUpdate.test.ts` do web passam.
- **Arquivos:** `lib/features/simulations/domain/{parameter_update,saved_values,simulation}.dart`, `test/features/simulations/parameter_update_test.dart`.

## T003 — Comparação e nome da cópia
**Situação:** Concluída · **Depende de:** — · **Cobre:** RN-009-26 a 28 · **Plano:** §3
- **Pronto quando:** empate, todas iguais, margem não aplicável, limite de 150 e emoji no corte têm teste.
- **Commit:** `feat(simulations): compara simulações salvas [T003]`
- **Resultado (29/12/2026):** `tool/check.sh` verde, 1.135 testes. O corte do nome conta em UTF-16, como o formulário, sem partir um caractere. `compareValues` serve também às linhas do design.
- **Arquivos:** `lib/features/simulations/domain/{compare_simulations,copy_name,simulation}.dart`, `test/features/simulations/compare_simulations_test.dart`.

## T004 — Dados
**Situação:** Concluída · **Depende de:** T001 · **Cobre:** RN-009-13, 14, 22 a 24, CA-M009-05, 14 · **Plano:** §4
- **Pronto quando:** o contrato cobre cada linha da §4 do plano, com total correto para dois materiais iguais, virada do dia, conflito e excluída.
- **Commit:** `feat(simulations): filtra, edita e exclui simulações [T004]`
- **Resultado (29/12/2026):** `tool/check.sh` verde; contrato local verde, 60 testes. `approve` virou `setStatus`. As opções dos filtros saem de `listOptions()` de impressoras e canais, com os arquivados.
- **Arquivos:** `lib/features/simulations/{domain/{simulation,simulation_repository}.dart,data/{simulation_datasource,simulation_repository_impl}.dart,presentation/detail/simulation_detail_cubit.dart}`, `lib/features/{printers,channels}/{domain,data}`, `lib/core/{records,sao_paulo}.dart`, `test/contract/simulation_contract_test.dart`, `test/features/simulations/{simulation_filters_test,simulations_fakes}.dart`, fakes de impressoras e canais.

## T005 — Busca, filtros e ordem
**Situação:** Concluída · **Depende de:** T004 · **Cobre:** RF-M009-01, 02 · **Plano:** §6
- **Pronto quando:** combinação, limpar, período inválido sem consulta, arquivados nas opções e falha das opções têm teste.
- **Commit:** `feat(simulations): busca e filtra simulações [T005]`
- **Resultado (29/12/2026):** `tool/check.sh` verde. Lista com busca, filtros e ordem.
- **Diferenças do design:** o botão da folha diz "Ver simulações", sem a contagem (não é requisito, e as outras listas fazem igual); o período usa dois campos ("Criadas de" e "Até"), como no web, para aceitar um só lado e mostrar o período invertido. A ordem usa a folha de escolha já existente.
- **Arquivos:** `lib/features/simulations/presentation/{list/simulation_list_page,list/simulation_filter_sheet,simulation_status}.dart`, `lib/shared/lists/filter_sheet.dart` (`canApply`), `lib/app/theme/app_icons.dart`, `test/features/simulations/simulation_list_test.dart`.

## T006 — Edição
**Situação:** Concluída · **Depende de:** T004 · **Cobre:** RF-M009-05, RN-M009-01, 02, 06, CA-M009-07, 10, 13, 15 · **Plano:** §5, §6
- Inclui a tela de regras mais novas e a conferência no destino, também em "Testar um preço".
- **Pronto quando:** os testes cobrem só o nome, só o peso, troca e volta, item arquivado, conflito com recarregar, excluída, saída e endereço direto com regras mais novas.
- **Commit:** `feat(simulations): edita simulação [T006]`
- **Resultado (29/12/2026):** `tool/check.sh` verde. Edição em `/simulations/:id/edit`, com a camada de valores salvos dentro dos valores do formulário, para aplicar parâmetros contar como alteração. Sem rascunho. Regras mais novas são conferidas no destino, na edição e no teste de preço. Itens arquivados aparecem marcados.
- **Ordem:** feita antes da T008; a entrada pelo botão "Editar" entra lá.
- **Arquivos:** `lib/features/simulations/presentation/{form/*,price_test/price_test_page,detail/simulation_detail_page,list/simulation_filter_sheet,simulations_area,update_required}.dart`, `lib/app/theme/app_icons.dart`, `test/features/simulations/{simulation_edit_test,simulation_fixtures}.dart`.

## T007 — Cópia
**Situação:** Concluída · **Depende de:** T003, T006 · **Cobre:** RF-M009-05, CA-M009-12, 16 · **Plano:** §5
- **Pronto quando:** a cópia abre sem alteração pendente, salva nas duas situações, não toca no rascunho e trata original inexistente.
- **Commit:** `feat(simulations): duplica simulação [T007]`
- **Resultado (29/12/2026):** `tool/check.sh` verde. Cópia em `/simulations/new?from=:id`, sem pendência ao abrir, sem tocar no rascunho. Corrigido no caminho: a leitura em paralelo embrulhava o erro, o que impediria reconhecer um registro excluído na edição e no "Recarregar".
- **Arquivos:** `lib/features/simulations/presentation/{simulations_area,form/simulation_form_page,form/simulation_form_cubit}.dart`, `test/features/simulations/simulation_copy_test.dart`.

## T008 — Ações do detalhe
**Situação:** Concluída · **Depende de:** T006, T007 · **Cobre:** RF-M009-03, 04, CA-M009-13 · **Plano:** §6
- **Pronto quando:** o menu muda conforme a situação, e voltar para Em análise e excluir tratam conflito, inexistente e resultado desconhecido.
- **Commit:** `feat(simulations): cria ações do detalhe [T008]`
- **Resultado (29/12/2026):** `tool/check.sh` verde. "Editar" ao lado de "Aprovar" e menu com voltar para Em análise, nova simulação, duplicar e excluir. "Atualizar parâmetros" entra no menu na T009 e "Comparar com outras" na T011. Os testes da 008 passaram a abrir "Nova simulação" pelo menu.
- **Arquivos:** `lib/features/simulations/presentation/detail/{simulation_detail_cubit,simulation_detail_page}.dart`, `test/features/simulations/{simulation_actions_test,simulation_save_test}.dart`.

## T009 — Atualizar parâmetros
**Situação:** Concluída · **Depende de:** T002, T008 · **Cobre:** RF-M009-06, RN-M009-03, CA-M009-04, 11 · **Plano:** §6
- **Pronto quando:** os testes cobrem aviso nas três telas, aplicar, cancelar pelos dois caminhos, substitutos, pendência no formulário, fontes que mudam e falha ao lê-las.
- **Commit:** `feat(simulations): atualiza parâmetros [T009]`
- **Resultado (29/12/2026):** `tool/check.sh` verde. Aviso no detalhe, na edição e na cópia; tela "Atualizar parâmetros" com antes e depois, substitutos, efeito e "Sem valor atual"; `/simulations/:id/edit?update=1` pelo detalhe.
- **Diferença do web:** a confirmação "Parâmetros atualizados. Salve para gravar." é uma nota no topo do formulário; como snackbar, cobria o botão de salvar.
- **Arquivos:** `lib/features/simulations/presentation/{update/update_page,update/update_texts,detail/simulation_detail_page,form/simulation_form_page,form/simulation_form_cubit,simulations_area}.dart`, `lib/app/theme/app_icons.dart`, `test/features/simulations/simulation_update_test.dart`.

## T010 — Comparar canais no detalhe
**Situação:** Concluída · **Depende de:** T006 · **Cobre:** RF-M009-09, RN-009-12 · **Plano:** §6
- **Pronto quando:** a linha do canal salvo é igual ao detalhe, e escolher outro abre a edição com ele e o preço da linha.
- **Commit:** `feat(simulations): compara canais no detalhe [T010]`
- **Resultado (29/12/2026):** `tool/check.sh` verde. "Comparar canais" no detalhe, com a linha do canal salvo igual ao resultado salvo e as outras com os valores salvos. Escolher outro abre `/simulations/:id/edit?channel=<id>`, sem gravar.
- **Arquivos:** `lib/features/simulations/presentation/{detail/simulation_detail_page,form/simulation_form_page,simulations_area}.dart`, `test/features/simulations/simulation_update_test.dart`.

## T011 — Seleção e comparação
**Situação:** Concluída · **Depende de:** T003, T005, T008 · **Cobre:** RF-M009-07, 08, RN-M009-04, 05, CA-M009-06, 17 · **Plano:** §6
- **Pronto quando:** as três entradas, o limite de 4, a seleção entre buscas, inexistente, endereço inválido, rótulos fixos e 360 px com fonte em 200% têm teste.
- **Commit:** `feat(simulations): seleciona e compara simulações [T011]`
- **Resultado (29/12/2026):** `tool/check.sh` verde, 1.189 testes. Seleção na lista (botão, toque longo e "Comparar com outras") e tabela em `/simulations/compare?ids=`, com cabeçalho e rótulos fixos. O desenho da tabela ficou em `CfCompareTable`, na galeria, porque medidas só são permitidas no visual.
- **Diferenças:** na seleção, a barra inferior do aplicativo continua visível; trocar de aba descarta a seleção. Diferença zero aparece como "igual", como no design.
- **Ajuste junto:** nomes de testes corrigidos para o número certo do critério.
- **Arquivos:** `lib/features/simulations/presentation/{compare/*,list/{comparison_selection,simulation_list_page},detail/simulation_detail_page,simulations_area}.dart`, `lib/shared/components/{cf_compare_table,cf_list_row,components}.dart`, `lib/app/{gallery/component_gallery_page,theme/app_icons,theme/app_dimens}.dart`, `test/features/simulations/simulation_compare_test.dart`.

## T012 — Validação
**Situação:** Concluída · **Depende de:** T001 a T011 · **Cobre:** todos os critérios
- `tool/check.sh`, `flutter test --tags contract` no Supabase **local** e `graphify update .`.
- Em aparelho, com o web no mesmo banco: CA-M009-01, 05, 06, 07 e 17.
- **Pronto quando:** cada critério tem evidência com data e aparelho ou está como **não verificado**, e o índice está em `in_validation`.
- **Commit:** `docs(sdd): registra validação da 009 [T012]`
- **Resultado (29/12/2026):** `tool/check.sh` verde (formatação, `flutter analyze` sem apontamentos, 1.189 testes); `flutter test --tags contract` no Supabase local, 61 verdes; `graphify update .` rodado. Sem aparelho conectado: nada foi verificado em aparelho.

| Critério | Evidência | Situação |
| --- | --- | --- |
| CA-M009-01 | `saved_values_test` | Só automatizado. Mudança feita no web e vista no aparelho: **não verificado** |
| CA-M009-02 | `saved_values_test`, `simulation_edit_test` | Verificado por teste |
| CA-M009-03 | Casos do web em `saved_values_test`, `parameter_update_test`, `compare_simulations_test` | Verificado por teste |
| CA-M009-04 | `simulation_update_test` | Verificado por teste |
| CA-M009-05 | Contrato (dois materiais do mesmo tipo, combinação, período) e `simulation_list_test` | Parcial: o total não foi comparado com o do web lado a lado |
| CA-M009-06 | `simulation_compare_test` (360 px, fonte em 200%) e casos do web | Só automatizado: **não verificado em aparelho** |
| CA-M009-07 | `simulation_edit_test` e contrato (`CF001`, `CF002`) | Parcial: edição cruzada entre web e aplicativo **não verificada** |
| CA-M009-08, 09 | `saved_values_test`, `simulation_edit_test` | Verificado por teste |
| CA-M009-10, 11 | `saved_values_test`, `parameter_update_test`, `simulation_update_test` | Verificado por teste |
| CA-M009-12, 16 | `simulation_copy_test` | Verificado por teste |
| CA-M009-13 | `simulation_edit_test`, `simulation_actions_test` | Verificado por teste |
| CA-M009-14 | `simulation_filters_test` (limites do dia) | Verificado por teste |
| CA-M009-15 | `simulation_edit_test` | Edição e teste de preço testados; comparar canais, copiar e o aviso de atualização usam a mesma conferência, sem teste próprio |
| CA-M009-17 | `simulation_compare_test` (semântica) | VoiceOver e TalkBack: **não verificado** |

- **Telas:** não houve conferência visual contra o design.

### Confirmação do usuário (29/12/2026)

A tabela acima é o retrato da T012. Depois dela, perguntado no arquivamento, o usuário respondeu que os testes de CA-M009-01, 05, 06, 07 e 17 (aparelho, web e leitor de tela) foram executados e **todos passaram**. Aparelhos e datas não foram informados, e o agente não presenciou os testes.

Reexecutado no arquivamento, depois do merge da `main` (`c241f8e`): `tool/check.sh` verde (1.189 testes) e `flutter test --tags contract` no Supabase local, 61 verdes.

## Cobertura

| Requisito | Tarefas |
| --- | --- |
| RF-M009-01, 02 | T004, T005 |
| RF-M009-03, 04 | T008 |
| RF-M009-05 | T006, T007 |
| RF-M009-06 | T002, T009 |
| RF-M009-07, 08 | T003, T011 |
| RF-M009-09 | T010 |
| CA-M009-01 | T001, T012 |
