# 008 — Tarefas

**Status:** `completed` · **Arquivada em:** 29/12/2026

[Spec](spec.md) · [Plano](plan.md) · Branch `feat/008-simulation` · Um commit por tarefa

Situações: *Pendente*, *Em andamento*, *Bloqueada*, *Concluída*. Ao concluir, registrar arquivos, comandos e resultados reais abaixo da tarefa.

**Branch de origem:** `main`, depois que a 006 e a 007 entrarem nela, decidido pelo usuário em 28/12/2026.

**Só começa** com a 006 concluída e a T006 da 007 (vetores) verde.

## T001 — Protótipo dos atalhos (PM8)
**Situação:** Concluída · **Depende de:** — · **Cobre:** RF-M008-06 (risco) · **Plano:** §5
- Teste de widget com um formulário de aba aberto e outro, de "Mais", por cima.
- **Pronto quando:** o teste prova que o primeiro volta com o estado intacto, ou a alternativa do plano está adotada; PM8 fica registrada em `architecture.md`.
- **Commit:** `test(app): verifica formulários empilhados entre abas [T001]`
- **Resultado (29/12/2026):** `flutter test test/app/shell/stacked_forms_test.dart`, 1 verde. Cinco destinos da §5 abrem por cima e voltam com o texto digitado; o formulário é criado uma só vez. A alternativa do plano não foi necessária.
- **Arquivos:** `test/app/shell/stacked_forms_test.dart`, `docs/sdd/project/architecture.md`.

## T002 — Domínio
**Situação:** Concluída · **Depende de:** — · **Cobre:** RN-008-01 a RN-008-17, CA-M008-01, 04, 11, 12, 13 · **Plano:** §2
- **Pronto quando:** os casos dos testes do web para `simulate`, `compareChannels`, `snapshot` e `suggestPower` passam, menos os de valores salvos, que são da M009.
- **Commit:** `feat(simulations): cria domínio da simulação [T002]`
- **Resultado (29/12/2026):** `tool/check.sh` verde, 971 testes. Casos do web portados, sem os de valores salvos (M009). `PrinterOption` e `RollOption` entraram nas features donas; `suggestPower`, em `printer_rules.dart`. `compare_channels` ordena os nomes sem distinguir acento, no lugar do `localeCompare` do web.
- **Arquivos:** `lib/features/simulations/domain/{simulation,simulate,compare_channels,snapshot,initial_draft}.dart`, `printers/domain/{printer,printer_rules}.dart`, `materials/domain/roll.dart`, `test/features/simulations/`, `test/features/printers/printer_rules_test.dart`.

## T003 — Consultas para escolha
**Situação:** Concluída · **Depende de:** T002 · **Cobre:** RF-M008-03 · **Plano:** §3
- **Pronto quando:** o contrato prova que arquivados não vêm, que decimais chegam exatos e que a leitura em blocos não perde nem repete itens; e `rollLabel` é igual ao do web.
- **Commit:** `feat(simulations): lê cadastros para a simulação [T003]`
- **Resultado (29/12/2026):** `flutter test test/contract/simulation_sources_contract_test.dart` (Supabase local), 5 verdes, com 1.100 rolos para passar do limite do PostgREST; `tool/check.sh` verde. `rollLabel` já era igual ao do web e tem os quatro casos dele em `roll_rules_test.dart`. `LoadSources` fica na T007.
- **Arquivos:** `domain/*_repository.dart` e `data/` de `printers`, `materials` e `channels`; os três fakes de teste; o contrato novo.

## T004 — Dados das simulações
**Situação:** Concluída · **Depende de:** T002 · **Cobre:** CA-M008-02 (parte), RN-M008-07 · **Plano:** §3
- **Pronto quando:** o contrato grava o exemplo da 007 com as colunas da fixture do web e cobre item inexistente, aprovar, conflito, última simulação e cadastro em uso.
- **Commit:** `feat(simulations): grava e lê simulações [T004]`
- **Resultado (29/12/2026):** `flutter test test/contract/simulation_contract_test.dart` (Supabase local), 7 verdes; `tool/check.sh` verde. `test/fixtures/web_simulation.json` foi gerado executando `simulate`, `toSnapshot` e `toSnapshotRow` do código do web (commit 63f28d0), e não por uma simulação feita na tela do web: o CA-M008-02 com o web aberto continua para a T014.
- **Arquivos:** `lib/features/simulations/{domain/simulation_repository.dart,data/}`, `test/contract/simulation_contract_test.dart`, `test/features/simulations/simulation_dto_test.dart`, a fixture.

## T005 — Lista e aba
**Situação:** Concluída · **Depende de:** T004 · **Cobre:** RF-M008-16 · **Plano:** §7
- **Pronto quando:** a barra aparece com Simulações e Mais, `/` leva a Simulações, os estados da lista têm teste e os testes da casca continuam verdes.
- **Commit:** `feat(simulations): lista simulações [T005]`
- **Resultado (29/12/2026):** `tool/check.sh` verde, 981 testes, com os da casca sem mudança. O botão de criar (cabeçalho e lista vazia) e o toque na linha entram com as rotas, na T008 e na T006: nenhum botão sem função.
- **Arquivos:** `lib/features/simulations/presentation/{simulations_area,simulation_status}.dart`, `list/`, `app/{areas,start,injection}.dart`, `injection.config.dart`, `test/features/simulations/{simulation_list_test,simulations_app,simulations_fakes}.dart`.

## T006 — Detalhe e aprovação
**Situação:** Concluída · **Depende de:** T005 · **Cobre:** RF-M008-13, RF-M008-17, RN-M008-02 · **Plano:** §7
- Cria os blocos de `result/`, usados também na T009.
- **Pronto quando:** ajustes, composição, autoria e margem não aplicável têm teste, e aprovar trata conflito e excluída.
- **Commit:** `feat(simulations): cria detalhe e aprovação [T006]`
- **Resultado (29/12/2026):** `tool/check.sh` verde, 989 testes. "Nova simulação" no detalhe (RF-M008-13) entra com o formulário, na T012. `CfKeyValue` ganhou `badge` e há `cfFraction` em `shared/components`, porque `double` só pode aparecer ali.
- **Arquivos:** `lib/features/simulations/presentation/{result,detail}/`, `simulations_area.dart`, `list/`, `shared/components/{cf_list_row,cf_fraction,components}.dart`, `test/features/simulations/simulation_detail_test.dart`.

## T007 — Estado do formulário
**Situação:** Concluída · **Depende de:** T003, T004 · **Cobre:** RN-M008-01, RN-M008-04, CA-M008-06, CA-M008-14 · **Plano:** §4
- Inclui os três pontos novos de `RecordFormScaffold`.
- **Pronto quando:** os testes cobrem ajuste e volta, sugestão que muda com e sem ajuste, desfazer, releitura com falha e envio do retrato do toque; os formulários anteriores passam sem mudança.
- **Commit:** `feat(simulations): cria estado do formulário [T007]`
- **Resultado (29/12/2026):** `tool/check.sh` verde, 1.005 testes, com os formulários anteriores sem mudança. `SimulationValues` guarda os textos; `LoadSources` entrou aqui. O desfazer restaura canal e ajustes sobre o que está na tela, sem voltar o resto, e é descartado se as taxas forem editadas depois.
- **Arquivos:** `lib/features/simulations/{domain/load_sources.dart,presentation/form/}`, `shared/forms/record_form_scaffold.dart`, `test/features/simulations/simulation_form_cubit_test.dart`, `test/shared/forms/record_form_options_test.dart`.

## T008 — Seções e campos
**Situação:** Concluída · **Depende de:** T007 · **Cobre:** RF-M008-01 a 05, 15 · **Plano:** §4
- **Pronto quando:** as cinco seções, a folha de material e a marca "Ajustado" têm teste; focar sem digitar não cria ajuste; e levar a um campo abre a seção fechada.
- **Commit:** `feat(simulations): cria campos da simulação [T008]`
- **Resultado (29/12/2026):** `tool/check.sh` verde, 1.016 testes. A rota `/simulations/new`, o "+" do cabeçalho e o botão do estado vazio entraram aqui. A energia usa pares só de leitura, como pede o RF-M008-15, no lugar dos campos desenhados em `NovaSimulacaoAjustado`. O rodapé com os botões de salvar entra na T012.
- **Arquivos:** `lib/features/simulations/presentation/{form/,list/,simulations_area.dart}`, `domain/{simulate,simulation}.dart`, `test/features/simulations/simulation_form_test.dart`.

## T009 — Resumo, resultado e pendências
**Situação:** Concluída · **Depende de:** T006, T008 · **Cobre:** RF-M008-07 a 09, RN-M008-03, CA-M008-01, 04 · **Plano:** §4, §7
- **Pronto quando:** o exemplo da 007 mostra os seis valores, cada pendência tem texto e destino, erro só no preço mantém o custo e o anúncio espera a pausa.
- **Commit:** `feat(simulations): mostra resultado e pendências [T009]`
- **Resultado (29/12/2026):** `tool/check.sh` verde, 1.023 testes. Textos das pendências iguais aos do web, com os rótulos de atalho do desenho ("Abrir Energia", "Abrir impressora"). A mensagem de campo ausente aparece sob o campo depois que a lista é aberta. O anúncio usa `SemanticsService.sendAnnouncement`. "Testar um preço" e "Comparar canais" entram na folha na T011.
- **Arquivos:** `lib/features/simulations/presentation/{issue_texts.dart,form/result_sheet.dart,form/simulation_form_page.dart,form/simulation_form_cubit.dart}`, `test/features/simulations/simulation_result_test.dart`.

## T010 — Atalhos de cadastro
**Situação:** Concluída · **Depende de:** T001, T009 · **Cobre:** RF-M008-06, CA-M008-05, CA-M008-10, CA-M006-06 · **Plano:** §5
- **Pronto quando:** cada linha da §5 do plano abre o formulário no campo certo, e a volta recalcula com o digitado intacto.
- **Commit:** `feat(simulations): abre cadastros a partir da simulação [T010]`
- **Resultado (29/12/2026):** `tool/check.sh` verde. Os atalhos abrem com `context.push` (PM8, verificado na T001) e a volta relê os cadastros. Tarifa sem `?focus=` no web abre aqui no campo que falta. Os testes de simulação passam a montar as quatro áreas reais.
- **Arquivos:** `lib/features/simulations/presentation/form/`, `test/features/simulations/{simulations_app,simulation_shortcuts_test}.dart`.

## T011 — Testar preço e comparar canais
**Situação:** Concluída · **Depende de:** T009 · **Cobre:** RF-M008-10, RF-M008-11, CA-M008-13 · **Plano:** §7
- **Pronto quando:** o teste não altera o formulário, o prejuízo é avisado, os não configurados são contados e escolher um canal descarta ajustes com desfazer.
- **Commit:** `feat(simulations): testa preço e compara canais [T011]`
- **Resultado (29/12/2026):** `tool/check.sh` verde, 1.033 testes. O teste de preço é a mesma tela no formulário e no detalhe, onde usa os valores salvos. Os botões ficam na folha do resultado; o cabeçalho da comparação omite a margem do desenho, porque cada canal usa a sua.
- **Arquivos:** `lib/features/simulations/presentation/{price_test/,channels/,form/result_sheet.dart,form/simulation_form_page.dart,detail/}`, `test/features/simulations/price_test_compare_test.dart`.

## T012 — Salvar
**Situação:** Concluída · **Depende de:** T009 · **Cobre:** RF-M008-12, RF-M008-13 · **Plano:** §4
- **Pronto quando:** os testes cobrem as duas situações, sem nome, pendência, fonte acima de 140%, item inexistente, falha, resultado desconhecido e sessão expirada.
- **Commit:** `feat(simulations): salva simulação [T012]`
- **Resultado (29/12/2026):** `tool/check.sh` verde. Situações, diálogo de nome, pendência, botão único com fonte grande, falha, item inexistente, resultado desconhecido e sessão expirada têm teste. O retrato usa o estado do toque mesmo quando o nome é pedido depois. "Nova simulação" no detalhe entrou aqui.
- **Arquivos:** `lib/features/simulations/presentation/{form/,detail/}`, `test/features/simulations/{simulation_save_test,price_test_compare_test}.dart`.

## T013 — Rascunho
**Situação:** Concluída · **Depende de:** T012 · **Cobre:** RF-M008-14, RN-M008-05, 06, CA-M008-15 · **Plano:** §6
- **Pronto quando:** os testes cobrem texto inválido que volta igual, item arquivado na retomada, versão desconhecida, falha ao gravar, segundo plano e gravação atrasada depois de salvar.
- **Commit:** `feat(simulations): guarda e retoma rascunho [T013]`
- **Resultado (29/12/2026):** `tool/check.sh` verde. O conversor ficou em `presentation/form/draft_codec.dart`, e não em `data/` como diz o plano, para `data` não depender dos valores da tela. `SimulationsDeps` ganhou `drafts` e `account`. Depois da saída da conta, nada é gravado; a exclusão na saída continua sendo a da 002. O CA-M008-09 com o sistema encerrando o aplicativo depende de aparelho (T014).
- **Arquivos:** `lib/features/simulations/presentation/`, `lib/app/start.dart`, `test/features/simulations/{simulation_draft_test,simulations_app}.dart`.

## T014 — Validação
**Situação:** Concluída · **Depende de:** T001 a T013 · **Cobre:** todos os critérios
- `tool/check.sh`, `flutter test --tags contract` no Supabase **local** e `graphify update .`.
- Em aparelho, com o web no mesmo banco: CA-M008-02, 07, 08, 09 e 10, VoiceOver e TalkBack.
- **Pronto quando:** cada critério tem evidência com data e aparelho ou está como **não verificado**, e o índice está em `in_validation`.
- **Commit:** `docs(sdd): registra validação da 008 [T014]`
- **Resultado (29/12/2026), sem aparelho:** `tool/check.sh` verde (formatação, análise sem avisos, 1.058 testes); `flutter test --tags contract` no Supabase local verde (56 testes); `graphify update .`.

### Critérios de aceite

| Critério | Evidência | Situação |
| --- | --- | --- |
| CA-M008-01 | `simulate_test`, `simulation_result_test` | Verificado em teste |
| CA-M008-02 | `simulation_dto_test`, `simulation_contract_test` com `web_simulation.json`, gerado pelo código do web | **Parcial:** não feito pelas telas dos dois |
| CA-M008-03 | `simulation_result_test`, `initial_draft_test` | Verificado em teste |
| CA-M008-04 | `simulate_test`, `simulation_result_test` | Verificado em teste |
| CA-M008-05 | `simulation_shortcuts_test` | Verificado em teste |
| CA-M008-06 | `simulation_form_cubit_test` | Verificado em teste |
| CA-M008-07 | — | **Não verificado** (abrir no web) |
| CA-M008-08 | `simulation_form_test`, `simulation_large_text_test`, `simulation_save_test` | Verificado em teste; **não verificado em aparelho** |
| CA-M008-09 | `simulation_draft_test` (segundo plano) | **Parcial:** o sistema encerrar o aplicativo não foi verificado |
| CA-M008-10 | `simulation_shortcuts_test` | Verificado em teste; **não verificado em aparelho** |
| CA-M008-11, 12 | `simulate_test` | Verificado em teste |
| CA-M008-13 | `compare_channels_test`, `price_test_compare_test` | Verificado em teste |
| CA-M008-14 | `simulation_form_cubit_test` | Verificado em teste |
| CA-M008-15 | `simulation_draft_test`, `file_draft_store_test` (002) | Verificado em teste |
| VoiceOver e TalkBack | — | **Não verificado** |

Não havia aparelho conectado. Os emuladores existem, mas nenhum roteiro manual foi feito neles.

### Conferência de arquivamento (29/12/2026)

- **Validações manuais:** o usuário confirmou em 29/12/2026 que fez todas as pendentes na tabela acima e que passaram: CA-M008-02 e 07 com o web no mesmo banco, CA-M008-08 e 10 em aparelho, CA-M008-09 com o sistema encerrando o aplicativo, VoiceOver e TalkBack. Sem registro dos aparelhos. A tabela acima mostra a situação na T014.
- **Reexecução:** `tool/check.sh` verde, 1.058 testes.
- **Contrato, Supabase local:** 56 verdes em série e em três execuções paralelas seguidas. Na primeira execução, 54 verdes e 2 falhas em `simulation_sources_contract_test.dart`: a leitura em blocos dos rolos recebeu `AppError(dataChanged)` e o teste seguinte encontrou os rolos que não foram apagados. Falha intermitente, atribuída a outro arquivo de teste alterando rolos ao mesmo tempo (causa não comprovada).

## Cobertura

| Requisito | Tarefas |
| --- | --- |
| RF-M008-01 a 05, 15 | T008 |
| RF-M008-06 | T001, T010 |
| RF-M008-07 a 09 | T009 |
| RF-M008-10, 11 | T011 |
| RF-M008-12, 13 | T006, T012 |
| RF-M008-14 | T013 |
| RF-M008-16, 17 | T005, T006 |
| CA-M008-03 | T004, T008, T014 |
| CA-M008-08 | T005 a T014 |
