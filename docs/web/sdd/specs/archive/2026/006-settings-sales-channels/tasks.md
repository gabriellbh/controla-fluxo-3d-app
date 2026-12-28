# Tarefas — 006

**Status final:** `completed` · **Concluída e arquivada em:** 24/12/2026, depois da reexecução das validações pelo `spec-react-archive`.

**Validação do arquivamento (24/12/2026):** `format:check`, `lint`, `typecheck` e `build` sem falhas; `test` 1040/1040; `test:e2e` 36/36; `test:docker` 54/54. Depois de `supabase db reset` no local: `db:lint` sem erros, `test:db` 306/306 e tipos gerados iguais aos versionados.

**Ressalvas**

- CA-006-05, RN-006-05, RN-006-06, RN-006-08 e RN-006-14 não foram verificados: dependem de simulações e vendas, que ainda não existem (008, 010 e 011).
- CA-006-06 e RF-006-07 (canal em uso) foram provados só na parte prevista na spec §9; a tela de simulação e o vínculo real ficam para a 008 e a 011.
- As migrations das specs 003 a 006 não foram conferidas no projeto hospedado.

Um commit por tarefa, na branch `feat/006-settings-sales-channels`, criada a partir do estado em que a 005 foi arquivada. Status possíveis: Pendente, Em andamento, Bloqueada e Concluída. Registre em cada tarefa os arquivos alterados, os comandos executados e os resultados.

Toda tarefa termina com `lint`, `typecheck`, `format:check` e `test` sem falhas. Tarefa com migration também exige `db:reset`, `db:lint`, `test:db` e `db:types`.

## T001 — Compartilha a paginação e as abas

- **Status:** Concluída
- **Objetivo:** Reaproveitar em Configurações o que hoje está preso a Materiais e exibir a tarifa.
- **Referências:** RNF-006-02, spec §7 (Formatos); plan §1, §4, §6, §9 e §10
- **Dependências:** nenhuma
- **Arquivos:** `src/infrastructure/supabase/page.ts`, `src/features/materials/data/*`, `src/features/materials/presentation/MaterialsNav.tsx`, `src/shared/ui/section-nav.tsx`, `src/shared/lib/format.ts`, testes, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`
- **Conclusão:**
  - Nenhuma verificação dos testes da 005 é alterada ou removida.
  - D45 a D49 registradas.
  - Status da 006 alterado para `in_progress` no índice.
- **Testes:** Unitários de `formatTariff` com 2 e 6 casas, zero e vazio; `SectionNav` com a aba atual marcada; todos os existentes de materiais.
- **Commit:** `refactor(shared): compartilha paginação e abas das áreas [T001]`
- **Evidência:** Red: 6 testes novos falhando. Green: `lint`, `typecheck`, `format:check` e `test` OK (75 arquivos, 865 testes); nenhuma verificação da 005 alterada.
- **Arquivos alterados:** `docs/sdd/index.md`, `docs/sdd/project/architecture.md`, `src/features/materials/data/materialTypeDatasource.ts`, `src/features/materials/data/rollDatasource.ts`, `src/features/materials/presentation/MaterialsNav.tsx`, `src/infrastructure/supabase/page.ts`, `src/shared/lib/format.test.ts`, `src/shared/lib/format.ts`, `src/shared/ui/section-nav.test.tsx`, `src/shared/ui/section-nav.tsx`

## T002 — Cria os parâmetros gerais no banco

- **Status:** Concluída
- **Objetivo:** Registro único, íntegro e protegido pelo banco.
- **Referências:** RF-006-02, RN-006-09 a RN-006-11, CA-006-01, CA-006-03, spec §3 e §4; plan §2.1 e §2.3
- **Dependências:** nenhuma
- **Arquivos:** `supabase/migrations/<timestamp>_create_app_settings.sql`, `supabase/tests/09_app_settings.test.sql`, `src/infrastructure/supabase/database.types.ts`
- **Conclusão:**
  - A instalação tem uma linha, sem tarifa, manutenção nem hora de trabalho, e com reserva 0.
  - Nenhum usuário cria ou exclui a linha.
- **Testes:** pgTAP dos valores iniciais; segunda linha recusada pelo índice; cada constraint; tarifa sem data e data sem tarifa; data de hoje, de amanhã e de 1999; orçamento sem horas e horas sem orçamento; horas zero; reserva de 99,99 e de 100; `select` e `update` permitidos a usuário ativo e negados a `anon` e a conta desativada; `insert` e `delete` negados a todos; versão e autoria pelo trigger; `02_security_guard` passando.
- **Commit:** `feat(database): cria os parâmetros gerais [T002]`
- **Evidência:** Red: `test:db` falhava sem a tabela. Green: `db:reset`, `db:lint` (sem erros), `test:db` (41 asserções novas), `db:types`, `lint`, `typecheck`, `format:check` e `test` OK.
- **Arquivos alterados:** `src/infrastructure/supabase/database.types.ts`, `supabase/migrations/20261224120000_create_app_settings.sql`, `supabase/tests/09_app_settings.test.sql`

## T003 — Cria os canais de venda no banco

- **Status:** Concluída
- **Objetivo:** Canais com limites, padrão único e permissões garantidos pelo banco.
- **Referências:** RF-006-06, RF-006-07, RF-006-10, RN-006-03, RN-006-04, RN-006-12, RN-006-13, CA-006-01, CA-006-04, CA-006-10 a CA-006-13, CA-006-15; plan §2.2, §2.3 e §8
- **Dependências:** T002
- **Arquivos:** `supabase/migrations/<timestamp>_create_sales_channels.sql`, `supabase/tests/10_sales_channels.test.sql`, `tests/docker/dbMigrate.test.ts`, `src/infrastructure/supabase/database.types.ts`
- **Conclusão:**
  - Os cinco canais iniciais não têm taxas nem estão configurados; Venda direta é o padrão.
  - Trocar o padrão ou falhar no meio nunca deixa dois.
- **Testes:** pgTAP dos dados iniciais; cada constraint; 50 + 20 + 30 recusado e 50 + 20 + 29,99 aceito; taxa de 4 sem forma recusada e taxa zero sem forma aceita; `is_configured` com a tabela de casos (cada valor ausente, todos zero); nome repetido com outra caixa, ativo e arquivado; função do padrão com sucesso, `CF001`, `CF002`, arquivado e padrão atual; exclusão recusada por tabela de teste com `on delete restrict`, com arquivamento aceito; cada operação e a função permitidas e negadas. Docker: migrations reaplicadas não recriam canal excluído nem desfazem edições de canal e parâmetros.
- **Commit:** `feat(database): cria os canais de venda [T003]`
- **Evidência:** `db:reset`, `db:lint` (sem erros), `test:db` (53 asserções novas), `db:types`, `vitest --config vitest.docker.config.ts tests/docker/dbMigrate.test.ts` (6 testes), `lint`, `typecheck`, `format:check` e `test` OK. O Postgres local responde `23503` à exclusão recusada por `on delete restrict`.
- **Arquivos alterados:** `src/infrastructure/supabase/database.types.ts`, `tests/docker/dbMigrate.test.ts`, `supabase/migrations/20261224120100_create_sales_channels.sql`, `supabase/tests/10_sales_channels.test.sql`

## T004 — Define as regras de parâmetros e canais

- **Status:** Concluída
- **Objetivo:** Regras puras, reaproveitáveis pela 007, 008 e 011.
- **Referências:** RF-006-03, RF-006-05, RF-006-08, RN-006-01 a RN-006-03, RN-006-09, CA-006-02, CA-006-04, CA-006-06, CA-006-09, spec §6; plan §3
- **Dependências:** nenhuma
- **Arquivos:** `src/features/settings/domain/*.ts`, `src/features/channels/domain/*.ts` e testes
- **Conclusão:** Nenhum arquivo importa React, Supabase ou código de tela.
- **Testes:** Unitários de R$ 60,00 ÷ 300 h = 0,20; orçamento zero; impressora com 0,30 e com zero prevalecendo sobre a geral; geral nos dois modos; nenhuma manutenção; cada pendência presente e ausente, com zero contando como configurado; canal padrão ausente e não configurado; soma com valores vazios, 99,99 e 100; data sugerida ao mudar, voltar ao salvo, apagar e com valor inválido.
- **Commit:** `feat(settings): define as regras de parâmetros e canais [T004]`
- **Evidência:** Testes unitários das duas features; `lint` (fronteiras de `domain/`), `typecheck`, `format:check` e `test` OK (890 testes). Numa primeira execução, com a máquina carregada, cinco testes de impressoras e materiais estouraram a espera da primeira tela; a repetição passou inteira.
- **Arquivos alterados:** `src/core/records.ts`, `src/features/channels/domain/ChannelRepository.ts`, `src/features/channels/domain/channelRules.test.ts`, `src/features/channels/domain/channelRules.ts`, `src/features/channels/domain/entities.ts`, `src/features/settings/domain/SettingsRepository.ts`, `src/features/settings/domain/entities.ts`, `src/features/settings/domain/settingsRules.test.ts`, `src/features/settings/domain/settingsRules.ts`

## T005 — Acessa parâmetros e canais no Supabase

- **Status:** Concluída
- **Objetivo:** Repositórios que devolvem entidades e erros da aplicação.
- **Referências:** RF-006-01, RF-006-04, RF-006-07, RF-006-10, RN-006-11, RNF-006-02; plan §4
- **Dependências:** T001, T003, T004
- **Arquivos:** `src/features/settings/data/*.ts`, `src/features/channels/data/*.ts`, `src/testing/settings/*.ts` e testes
- **Conclusão:**
  - Nenhuma linha crua sai de `data/`.
  - Salvar uma categoria não envia colunas das outras.
  - O servidor simulado repete as regras do banco usadas nas telas: versão, nome repetido, uso, padrão único e "configurado".
- **Testes:** Unitários dos mappers; repositórios com MSW: cada categoria, versão antiga, linha ausente, filtros, página além do fim, busca com `%`, `_`, `,` e aspas, decimal enviado como texto, canal padrão existente e ausente e cada erro da tabela do plano §4.
- **Commit:** `feat(settings): acessa parâmetros e canais no Supabase [T005]`
- **Evidência:** Testes de mappers e repositórios com MSW; `lint`, `typecheck`, `format:check` e `test` OK (926 testes).
- **Arquivos alterados:** `src/features/channels/data/channelDatasource.ts`, `src/features/channels/data/channelMapper.test.ts`, `src/features/channels/data/channelMapper.ts`, `src/features/channels/data/channelRepository.test.ts`, `src/features/channels/data/channelRepository.ts`, `src/features/settings/data/settingsDatasource.ts`, `src/features/settings/data/settingsMapper.test.ts`, `src/features/settings/data/settingsMapper.ts`, `src/features/settings/data/settingsRepository.test.ts`, `src/features/settings/data/settingsRepository.ts`, `src/testing/settings/app.ts`, `src/testing/settings/fakeServer.ts`, `src/testing/settings/msw.ts`

## T006 — Lista os canais

- **Status:** Concluída
- **Objetivo:** Ver as condições de cada canal e o que falta configurar.
- **Referências:** RF-006-06, RF-006-07, CA-006-01, RNF-006-01, spec §7; plan §5 e §6
- **Dependências:** T005
- **Arquivos:** `src/features/channels/presentation/*`, `src/app/router.tsx` e testes
- **Conclusão:**
  - Taxa vazia aparece como `—`, nunca zero; taxa fixa mostra a forma.
  - `/settings` continua em construção até a T010.
- **Testes:** Integração dos quatro estados, "Nenhum canal ativo", busca, filtro de situação no endereço, marcas "Padrão", "Não configurado" e "Arquivado", ordenação e cartões no celular.
- **Commit:** `feat(channels): lista canais de venda [T006]`
- **Evidência:** Integração com MSW (estados, busca, situação, marcas, ordenação e cartões); `lint`, `typecheck`, `format:check` e `test` OK. `DataTable` passou a ocultar "Ordenar por" no celular quando não há coluna ordenável.
- **Arquivos alterados:** `src/app/router.tsx`, `src/shared/ui/data-table.tsx`, `src/features/channels/presentation/ChannelListPage.test.tsx`, `src/features/channels/presentation/ChannelListPage.tsx`, `src/features/channels/presentation/SettingsNav.tsx`, `src/features/channels/presentation/channelColumns.tsx`, `src/features/channels/presentation/channelKeys.ts`, `src/features/channels/presentation/labels.ts`, `src/features/channels/presentation/useChannels.ts`

## T007 — Cadastra canais

- **Status:** Concluída
- **Objetivo:** Registrar as condições de um canal vendo a soma dos percentuais.
- **Referências:** RF-006-07 a RF-006-09, RF-006-11, RN-006-03, RN-006-04, CA-006-04, CA-006-10, CA-006-12, CA-006-15; plan §6
- **Dependências:** T006
- **Arquivos:** `src/features/channels/presentation/*`, `src/app/router.tsx` e testes
- **Conclusão:**
  - A tela mostra a explicação da taxa fixa e o aviso sobre a fonte oficial.
  - Depois de salvar, vai a `/settings/channels/:id`, criado na T008.
- **Testes:** Unitários do schema, com cada mensagem da spec §7; integração da soma ao digitar (vazia, parcial, inválida, 99,99% e 100%), taxas zero, taxa vazia, taxa sem forma, nome repetido, envio duplo, falha de rede e saída sem salvar.
- **Commit:** `feat(channels): cadastra canais com soma dos percentuais [T007]`
- **Evidência:** Unitários do schema com as mensagens da spec §7 e integração do formulário; `lint`, `typecheck`, `format:check` e `test` OK (960 testes).
- **Arquivos alterados:** `src/app/router.tsx`, `src/features/channels/presentation/ChannelForm.tsx`, `src/features/channels/presentation/ChannelFormFields.tsx`, `src/features/channels/presentation/FixedFeeBasisField.tsx`, `src/features/channels/presentation/NewChannelPage.test.tsx`, `src/features/channels/presentation/NewChannelPage.tsx`, `src/features/channels/presentation/PercentSum.tsx`, `src/features/channels/presentation/schema.test.ts`, `src/features/channels/presentation/schema.ts`

## T008 — Consulta e edita canais

- **Status:** Concluída
- **Objetivo:** Configurar os canais iniciais e corrigir taxas.
- **Referências:** RF-006-07, RN-006-04, RN-006-13, CA-006-10; plan §5 e §6
- **Dependências:** T007
- **Arquivos:** `src/features/channels/presentation/*`, `src/app/router.tsx` e testes
- **Conclusão:** Canal não configurado abre com os campos vazios e a orientação da spec §7; depois de salvo, perde a marca.
- **Testes:** Integração do detalhe configurado e não configurado, "Sistema" como autor, identificador inválido e inexistente, edição, edição de arquivado, conflito com as duas opções e registro excluído durante a edição.
- **Commit:** `feat(channels): consulta e edita canais [T008]`
- **Evidência:** Integração do detalhe e da edição (não configurado, "Sistema", inválido, inexistente, arquivado, conflito e excluído); `lint`, `typecheck`, `format:check` e `test` OK (972 testes).
- **Arquivos alterados:** `src/app/router.tsx`, `src/features/channels/presentation/useChannels.ts`, `src/features/channels/presentation/ChannelDetailPage.test.tsx`, `src/features/channels/presentation/ChannelDetailPage.tsx`, `src/features/channels/presentation/ChannelDetails.tsx`, `src/features/channels/presentation/EditChannelPage.tsx`

## T009 — Define o padrão, arquiva e exclui canais

- **Status:** Concluída
- **Objetivo:** Escolher o canal inicial e retirar canais de uso.
- **Referências:** RF-006-07, RF-006-10, RN-006-12, RN-006-13, CA-006-11, CA-006-12; plan §2.2, §5 e §6
- **Dependências:** T008
- **Arquivos:** `src/features/channels/presentation/*` e testes
- **Conclusão:**
  - Arquivar ou excluir o padrão avisa que o sistema fica sem padrão.
  - Exclusão recusada por uso oferece "Arquivar", salvo se já arquivado.
- **Testes:** Integração de cada confirmação e cancelamento; troca do padrão; ação ausente no padrão e em arquivado; reativação com e sem nome repetido; conflito; exclusão em uso seguida de arquivamento; registro já excluído; volta à lista atualizada.
- **Commit:** `feat(channels): define o padrão, arquiva e exclui canais [T009]`
- **Evidência:** Integração de cada ação, confirmação e falha; `lint`, `typecheck`, `format:check` e `test` OK (985 testes).
- **Arquivos alterados:** `src/features/channels/presentation/ChannelDetailPage.tsx`, `src/features/channels/presentation/useChannels.ts`, `src/features/channels/presentation/ChannelActions.test.tsx`, `src/features/channels/presentation/ChannelActions.tsx`

## T010 — Mostra o resumo e o que falta configurar

- **Status:** Concluída
- **Objetivo:** Saber, em uma tela, o que está definido e o que impede uma simulação.
- **Referências:** RF-006-01, RF-006-02, RF-006-05, CA-006-01, spec §6 (O que falta para simular) e §7; plan §5 e §6
- **Dependências:** T009
- **Arquivos:** `src/features/settings/presentation/{settingsKeys.ts,useSettings.ts,SettingsPage.tsx,PendingList.tsx}`, `src/app/{router.tsx,routes.test.tsx}`, `tests/e2e/fakeSupabase.ts` e testes
- **Conclusão:**
  - `/settings` deixa de mostrar "Em construção".
  - Falha ao consultar o canal padrão não impede o resto do resumo.
  - "Editar" aponta para as rotas criadas nas T011 e T012.
- **Testes:** Integração de carregando, erro e nova tentativa; instalação nova com as quatro pendências; cada atalho e seu destino; canal padrão ausente, não configurado e com falha; zero como valor configurado; "Tudo configurado para simular."; `navigation.spec.ts` passando.
- **Commit:** `feat(settings): mostra parâmetros e pendências [T010]`
- **Evidência:** Integração do resumo e das pendências; `lint`, `typecheck`, `format:check`, `test` (992 testes) e `playwright test tests/e2e/navigation.spec.ts` (3 testes) OK.
- **Arquivos alterados:** `src/app/router.tsx`, `src/app/routes.test.tsx`, `src/features/channels/presentation/useChannels.ts`, `tests/e2e/fakeSupabase.ts`, `src/features/settings/presentation/PendingList.tsx`, `src/features/settings/presentation/SettingsPage.test.tsx`, `src/features/settings/presentation/SettingsPage.tsx`, `src/features/settings/presentation/SettingsSummary.tsx`, `src/features/settings/presentation/settingsKeys.ts`, `src/features/settings/presentation/useSettings.ts`

## T011 — Edita a tarifa de energia

- **Status:** Concluída
- **Objetivo:** Registrar o kWh e quando ele foi atualizado.
- **Referências:** RF-006-01, RF-006-05, RN-006-09, RN-006-11, CA-006-09, CA-006-14; plan §6 (Energia)
- **Dependências:** T010
- **Arquivos:** `src/features/settings/presentation/energy/*`, `src/app/router.tsx` e testes
- **Conclusão:**
  - A data exibida no campo é sempre a que será salva.
  - Data editada pelo usuário não é trocada pela sugestão.
- **Testes:** Unitários do schema, com cada mensagem da spec §7; integração da data sugerida, restaurada, apagada e editada; 6 casas; zero; foco pelo atalho; conflito com alteração em outra categoria; envio duplo; falha de rede e saída sem salvar.
- **Commit:** `feat(settings): edita a tarifa de energia [T011]`
- **Evidência:** Unitários do schema e integração (data sugerida, restaurada, apagada e editada, 6 casas, zero, atalho, conflito, envio duplo, rede e saída); `lint`, `typecheck`, `format:check` e `test` OK (1014 testes). `formatNumber` passou a aceitar até 6 casas, para a mensagem de limite não arredondar.
- **Arquivos alterados:** `src/app/router.tsx`, `src/shared/lib/format.ts`, `src/features/settings/presentation/CategoryForm.tsx`, `src/features/settings/presentation/CategoryPage.tsx`, `src/features/settings/presentation/energy/EnergyForm.tsx`, `src/features/settings/presentation/energy/EnergyPage.test.tsx`, `src/features/settings/presentation/energy/EnergyPage.tsx`, `src/features/settings/presentation/energy/schema.test.ts`, `src/features/settings/presentation/energy/schema.ts`, `src/features/settings/presentation/useCategoryForm.ts`

## T012 — Edita manutenção, mão de obra e produção

- **Status:** Concluída
- **Objetivo:** Completar os parâmetros usados no custo.
- **Referências:** RF-006-01 a RF-006-05, RN-006-02, RN-006-10, CA-006-02, CA-006-03, CA-006-08; plan §6
- **Dependências:** T011
- **Arquivos:** `src/features/settings/presentation/{maintenance,labor,production}/*`, `src/app/router.tsx` e testes
- **Conclusão:**
  - Alternar o modo não apaga nem esconde valores ou erros.
  - Salvar sem valor no modo escolhido mantém "Não configurado".
- **Testes:** Unitários dos schemas; integração de R$ 60,00 e 300 h mostrando R$ 0,20/h, horas zero, só orçamento, só horas, troca de modo com os dois preenchidos, custo zero, hora de trabalho vazia e zero, reserva vazia, 99,99% e 100%, foco pelo atalho e saída sem salvar.
- **Commit:** `feat(settings): edita manutenção, mão de obra e produção [T012]`
- **Evidência:** Unitários dos schemas e integração dos três formulários; `lint`, `typecheck`, `format:check` e `test` OK (1040 testes).
- **Arquivos alterados:** `src/app/router.tsx`, `src/features/settings/presentation/labor/LaborForm.tsx`, `src/features/settings/presentation/labor/LaborPage.tsx`, `src/features/settings/presentation/labor/schema.ts`, `src/features/settings/presentation/maintenance/BudgetPreview.tsx`, `src/features/settings/presentation/maintenance/MaintenanceForm.tsx`, `src/features/settings/presentation/maintenance/MaintenancePage.test.tsx`, `src/features/settings/presentation/maintenance/MaintenancePage.tsx`, `src/features/settings/presentation/maintenance/schema.test.ts`, `src/features/settings/presentation/maintenance/schema.ts`, `src/features/settings/presentation/production/LaborProduction.test.tsx`, `src/features/settings/presentation/production/ProductionForm.tsx`, `src/features/settings/presentation/production/ProductionPage.tsx`, `src/features/settings/presentation/production/schema.test.ts`, `src/features/settings/presentation/production/schema.ts`

## T013 — Prova os critérios de ponta a ponta e documenta

- **Status:** Concluída
- **Objetivo:** Comprovar o fluxo com navegador, imagem e banco reais.
- **Referências:** CA-006-01, CA-006-04, CA-006-07, CA-006-09, CA-006-11, CA-006-14, RNF-006-01, RNF-006-02; plan §8 e §10
- **Dependências:** T012
- **Arquivos:** `tests/e2e/settings.spec.ts`, `tests/docker/settings.test.ts`, `README.md`, `docs/sdd/constitution.md`, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`, `spec.md`
- **Conclusão:**
  - Um usuário salva, atualiza a página e vê os valores; outro usuário vê os mesmos.
  - Dois usuários editam categorias diferentes, e o segundo recebe o aviso de conflito.
  - Uma tarifa com 6 casas chega ao banco exata.
  - O teste Docker devolve parâmetros, canais iniciais e padrão ao estado original.
  - A constituição registra `SectionNav`, `fetchPage` e a regra de um formulário por rota.
  - O README descreve Configurações e a necessidade de `db migrate`.
  - Status alterado para `in_validation`.
- **Testes:** Playwright: tarifa pelo atalho e canal, só por teclado; data sugerida no campo nativo; gravação sem rede; 360 px sem rolagem lateral. Execução completa de `lint`, `typecheck`, `format:check`, `test`, `test:db`, `db:lint`, `test:e2e`, `test:docker` e `build`.
- **Commit:** `test(settings): valida configurações e canais e documenta o uso [T013]`
- **Evidência:** `db:reset`, `db:lint`, `test:db` (306 asserções), `db:types` (sem diferença), `lint`, `typecheck`, `format:check`, `test:e2e` (36), `test:docker` (54) e `build` OK. `test`: 1040 testes OK em três execuções seguidas; uma execução anterior, com a máquina carregada (load ≈ 9), teve 2 falhas por estouro da espera de 1 s pela primeira tela (`RollListPage` e `EnergyPage`). Status da spec: `in_validation`. Não testado em projeto Supabase hospedado.
- **Arquivos alterados:** `README.md`, `docs/sdd/constitution.md`, `docs/sdd/index.md`, `docs/sdd/project/architecture.md`, `tests/docker/settings.test.ts`, `tests/e2e/settings.spec.ts`

## Rastreabilidade

| Requisito | Tarefas | Requisito | Tarefas |
| --- | --- | --- | --- |
| RF-006-01 | T005, T010 a T012 | RN-006-03 | T003, T004, T007 |
| RF-006-02 | T002, T010, T012 | RN-006-04 | T003, T007, T008 |
| RF-006-03 | T004, T012 | RN-006-05 | 008 e 011 |
| RF-006-04 | T005, T012 | RN-006-06 | 008, 010 e 011 |
| RF-006-05 | T004, T010 a T012 | RN-006-07 | Nenhuma: nada a construir |
| RF-006-06 | T003, T006 | RN-006-08 | 008 e 011 |
| RF-006-07 | T003, T005 a T009 | RN-006-09 | T002, T004, T011 |
| RF-006-08 | T004, T007 | RN-006-10 | T002, T012 |
| RF-006-09 | T007 | RN-006-11 | T002, T005, T011 |
| RF-006-10 | T003, T005, T009 | RN-006-12 | T003, T009 |
| RF-006-11 | T007 | RN-006-13 | T003, T008, T009 |
| RN-006-01 | T004; exibição na 008 | RN-006-14 | 008 |
| RN-006-02 | T004, T012 | RNF-006-01 | T006, T013 |
| | | RNF-006-02 | T001, T005, T013 |

| Critério | Tarefas | Critério | Tarefas |
| --- | --- | --- | --- |
| CA-006-01 | T002, T003, T006, T010, T013 | CA-006-09 | T004, T011, T013 |
| CA-006-02 | T004, T012 | CA-006-10 | T003, T007, T008 |
| CA-006-03 | T002, T012 | CA-006-11 | T003, T009, T013 |
| CA-006-04 | T003, T004, T007, T013 | CA-006-12 | T003, T007, T009 |
| CA-006-05 | 008 | CA-006-13 | T003 |
| CA-006-06 | T004; tela na 008 | CA-006-14 | T011, T013 |
| CA-006-07 | T013 | CA-006-15 | T003, T007 |
| CA-006-08 | T012 | | |

RN-006-05, RN-006-06, RN-006-08, RN-006-14 e CA-006-05 não têm tarefa aqui: dependem de simulações e vendas, que ainda não existem.
