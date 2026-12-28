# Tarefas — 005

**Status final:** `completed` · **Concluída e arquivada em:** 23/12/2026, depois da reexecução das validações pelo `spec-react-archive`. Os caminhos em `specs/active/` citados nas tarefas são históricos.

**Validação do arquivamento (23/12/2026):** `format:check`, `lint`, `typecheck` e `build` sem falhas; `test` 858/858; `test:e2e` 32/32; `test:docker` 49/49. Depois de `supabase db reset` no local: `db:lint` sem erros, `test:db` 212/212 e tipos gerados iguais aos versionados.

**Ressalvas**

- CA-005-02 e CA-005-05 foram provados só na parte prevista na spec §9; a escolha do rolo na simulação e o vínculo real ficam para a 008.
- CA-005-04, RN-005-05 e RN-005-06 não foram verificados: dependem de simulações, que ainda não existem (008).
- As migrations das specs 003, 004 e 005 não foram conferidas no projeto hospedado.
- Nas tarefas T008 e T010 a T013, testes e telas foram escritos juntos, sem execução vermelha separada.

Um commit por tarefa, na branch `feat/005-materials`, criada a partir do estado em que a 004 foi arquivada. Status possíveis: Pendente, Em andamento, Bloqueada e Concluída. Registre em cada tarefa os arquivos alterados, os comandos executados e os resultados.

Toda tarefa termina com `lint`, `typecheck`, `format:check` e `test` sem falhas. Tarefa com migration também exige `db:reset`, `db:lint`, `test:db` e `db:types`.

## T001 — Prepara cálculo, datas e campos comuns

- **Status:** Concluída
- **Objetivo:** Multiplicar sem ponto flutuante, validar datas e exibir custo por kg.
- **Referências:** RF-005-06, RN-005-02, RNF-005-02, CA-005-10, spec §4 e §7; plan §3, §6, §9 e §10; P16
- **Dependências:** nenhuma
- **Arquivos:** `src/core/decimalMath.ts`, `src/shared/lib/{dates,fieldSchemas,format}.ts`, `src/shared/ui/{date-input,weight-input,decimal-input,money-input}.tsx`, testes, `docs/sdd/project/architecture.md`
- **Conclusão:**
  - "Hoje" é o dia em São Paulo, mesmo com o computador em outro fuso.
  - Data incompleta é recusada, não tratada como vazia.
  - `MoneyInput` sem `minDecimals` se comporta como antes.
  - D41 a D44, P15 e P16 registradas.
- **Testes:** Unitários de multiplicação além da precisão de `number`; data vazia, de hoje, de amanhã, de 1999, incompleta e às 23h30 e 0h30 de São Paulo; `R$ 110,00/kg`; campo com 6 casas mostrando `110,00` e `133,333333`; peso formatado.
- **Commit:** `feat(shared): valida datas e calcula custo por quilograma [T001]`
- **Arquivos alterados:** `docs/sdd/project/architecture.md`, `src/core/decimalMath.test.ts`, `src/core/decimalMath.ts`, `src/shared/lib/fieldSchemas.ts`, `src/shared/lib/format.test.ts`, `src/shared/lib/format.ts`, `src/shared/ui/decimal-input.tsx`, `src/shared/ui/money-input.tsx`, `src/shared/lib/dateField.test.ts`, `src/shared/lib/dates.test.ts`, `src/shared/lib/dates.ts`, `src/shared/ui/date-input.tsx`, `src/shared/ui/date-weight-inputs.test.tsx`, `src/shared/ui/weight-input.tsx`
- **Evidências:** Red: 5 falhas e 3 arquivos sem módulo; green: `lint`, `typecheck`, `format:check` ok e `test` com 714 passando. D41 a D44, P15 e P16 registradas.

## T002 — Compartilha as peças das telas de cadastro

- **Status:** Concluída
- **Objetivo:** Reaproveitar em Materiais o que hoje está preso a Impressoras.
- **Referências:** plan §6 (tabela de peças) e §11
- **Dependências:** T001
- **Arquivos:** `src/features/printers/presentation/*`, `src/shared/ui/{query-state,filter-select,badge,decimal-field,record-not-found,action-failure,detail-section,form-section,confirm-dialog}.tsx`, `src/shared/lib/{fieldSchemas,uuid}.ts` e testes
- **Conclusão:**
  - Nenhuma tela de impressora muda de texto ou comportamento.
  - Nenhuma verificação dos testes da 004 é alterada ou removida.
  - `ConfirmDialog` continua destrutivo quando `confirmVariant` não é informado.
- **Testes:** Todos os existentes de impressoras, unitários e `printers.spec.ts`; `ConfirmDialog` com botão comum; `ActionFailure` sem a ação de arquivar.
- **Commit:** `refactor(shared): compartilha as peças das telas de cadastro [T002]`
- **Arquivos alterados:** `src/features/printers/presentation/ActionFailure.tsx`, `src/features/printers/presentation/EditPrinterPage.tsx`, `src/features/printers/presentation/NewPrinterPage.tsx`, `src/features/printers/presentation/PrinterActions.tsx`, `src/features/printers/presentation/PrinterBadge.tsx`, `src/features/printers/presentation/PrinterDecimalField.tsx`, `src/features/printers/presentation/PrinterDetailPage.tsx`, `src/features/printers/presentation/PrinterDetails.tsx`, `src/features/printers/presentation/PrinterFilter.tsx`, `src/features/printers/presentation/PrinterFormFields.tsx`, `src/features/printers/presentation/PrinterListPage.tsx`, `src/features/printers/presentation/PrinterNotFound.tsx`, `src/features/printers/presentation/QueryState.tsx`, `src/features/printers/presentation/printerColumns.tsx`, `src/features/printers/presentation/schema.ts`, `src/features/printers/presentation/usePrinters.ts`, `src/shared/lib/fieldSchemas.ts`, `src/shared/ui/confirm-dialog.tsx`, `src/shared/lib/uuid.test.ts`, `src/shared/lib/uuid.ts`, `src/shared/ui/action-failure.test.tsx`, `src/shared/ui/action-failure.tsx`, `src/shared/ui/badge.tsx`, `src/shared/ui/confirm-dialog.test.tsx`, `src/shared/ui/decimal-field.tsx`, `src/shared/ui/detail-section.tsx`, `src/shared/ui/filter-select.tsx`, `src/shared/ui/form-section.tsx`, `src/shared/ui/query-state.tsx`, `src/shared/ui/record-not-found.tsx`
- **Evidências:** Testes novos de `ConfirmDialog`, `ActionFailure` e `isUuid`; nenhum teste da 004 alterado. `lint`, `typecheck`, `format:check` ok, `test` com 720 e `playwright test` com 27 passando.

## T003 — Acrescenta o custo padrão aos tipos

- **Status:** Concluída
- **Objetivo:** Tipos editáveis, com custo e data garantidos pelo banco.
- **Referências:** RF-005-01, RF-005-02, RF-005-07, RN-005-08 a RN-005-10, CA-005-08, CA-005-09, CA-005-12, spec §3; plan §2.1 e §2.3
- **Dependências:** nenhuma
- **Arquivos:** `supabase/migrations/<timestamp>_extend_material_types.sql`, `supabase/tests/06_material_types.test.sql`, `src/infrastructure/supabase/database.types.ts`
- **Conclusão:**
  - Os quatro tipos iniciais continuam com versão 1, sem autor e sem custo.
  - A data enviada pelo navegador é ignorada.
- **Testes:** pgTAP de custo zero, negativo e acima do limite; data ao criar com custo, ao mudar, ao renomear, ao regravar o mesmo valor e ao apagar; nome repetido com outra caixa; exclusão do PLA recusada (`23503`) e de tipo sem uso aceita; cada operação permitida a usuário ativo e negada a `anon` e a conta desativada; `02_security_guard` passando.
- **Commit:** `feat(database): acrescenta custo padrão aos tipos de material [T003]`
- **Arquivos alterados:** `src/infrastructure/supabase/database.types.ts`, `supabase/tests/06_material_types.test.sql`, `supabase/migrations/20261224012046_extend_material_types.sql`
- **Evidências:** pgTAP vermelho antes da migration (coluna inexistente). Depois: `db:reset`, `db:lint` (sem erros), `test:db` PASS com 32 verificações no arquivo 06 (inclui `02_security_guard`), `db:types`, `lint`, `typecheck`, `format:check` e `test` ok.

## T004 — Cria os rolos no banco

- **Status:** Concluída
- **Objetivo:** Integridade e permissões dos rolos garantidas pelo banco.
- **Referências:** RF-005-04, RF-005-08, RF-005-09, RN-005-02, RN-005-10, RN-005-11, CA-005-02, CA-005-03, CA-005-05, CA-005-10; plan §2.2, §2.3 e §8; P15
- **Dependências:** T003
- **Arquivos:** `supabase/migrations/<timestamp>_create_filament_rolls.sql`, `supabase/tests/08_filament_rolls.test.sql`, `src/infrastructure/supabase/database.types.ts`, `docs/sdd/project/architecture.md`
- **Conclusão:**
  - Peso zero devolve `23514`, não erro de divisão.
  - P15 verificada e registrada.
- **Testes:** pgTAP de cada constraint; preço e frete zero; frete omitido vira zero; data de hoje, de amanhã e de 1999; `cost_per_gram` com a tabela de casos do `domain/`; dois rolos iguais; tipo com rolo ativo ou arquivado não excluído; tipo inexistente recusado (`23503`); exclusão recusada por tabela de teste com `on delete restrict`, com arquivamento aceito; versão e autoria pelo trigger; cada operação permitida e negada.
- **Commit:** `feat(database): cria os rolos de filamento [T004]`
- **Arquivos alterados:** `docs/sdd/project/architecture.md`, `src/infrastructure/supabase/database.types.ts`, `supabase/migrations/20261224012307_create_filament_rolls.sql`, `supabase/tests/08_filament_rolls.test.sql`
- **Evidências:** pgTAP vermelho antes da migration (relação inexistente). Depois: `db:reset`, `db:lint` (sem erros), `test:db` PASS com 35 verificações no arquivo 08, `db:types`, `lint`, `typecheck`, `format:check` e `test` ok. P15 verificada no local.

## T005 — Define as regras de custo do rolo

- **Status:** Concluída
- **Objetivo:** Regras puras, reaproveitáveis pela 007 e pela 008.
- **Referências:** RN-005-01 a RN-005-04, CA-005-01, CA-005-06, CA-005-07; plan §3
- **Dependências:** T001
- **Arquivos:** `src/features/materials/domain/{entities,MaterialTypeRepository,RollRepository,rollRules}.ts` e testes
- **Conclusão:** Nenhum arquivo importa React, Supabase ou código de tela.
- **Testes:** Unitários de R$ 110,00, R$ 0,1100/g e R$ 110,00/kg; 750 g custando exatamente 100; cópia de 133,333333; custo zero; valores máximos com 0,01 g; tabela de casos compartilhada com o pgTAP; identificação sem marca, sem cor e sem as duas.
- **Commit:** `feat(materials): define as regras de custo do rolo [T005]`
- **Arquivos alterados:** `src/features/materials/domain/MaterialTypeRepository.ts`, `src/features/materials/domain/RollRepository.ts`, `src/features/materials/domain/entities.ts`, `src/features/materials/domain/rollRules.test.ts`, `src/features/materials/domain/rollRules.ts`
- **Evidências:** Red por módulo inexistente; depois `lint` (inclui as fronteiras do `domain/`), `typecheck`, `format:check` e `test` ok. `rollCostFor` ganhou o parâmetro `scale`, para o custo por grama e por kg reaproveitarem a mesma conta.

## T006 — Acessa tipos e rolos no Supabase

- **Status:** Concluída
- **Objetivo:** Repositórios que devolvem entidades e erros da aplicação.
- **Referências:** RF-005-02 a RF-005-05, RF-005-07 a RF-005-09, RF-005-11, RNF-005-02; plan §4
- **Dependências:** T002, T004, T005
- **Arquivos:** `src/features/materials/data/*.ts`, `src/core/errors/{AppError,errorMapper}.ts`, `src/testing/materials/*.ts` e testes
- **Conclusão:**
  - Nenhuma linha crua sai de `data/`.
  - `23503` ao gravar vira `MISSING_REFERENCE`; ao excluir, `IN_USE`.
  - O servidor simulado repete as regras do banco usadas nas telas: versão, nome repetido, uso, tipo inexistente e data do custo.
- **Testes:** Unitários dos mappers; repositórios com MSW: filtros, cada ordenação com data vazia no fim, página além do fim, busca com `%`, `_`, `,` e aspas, decimal enviado como texto, cópia do custo com versão antiga e cada erro da tabela do plano §4.
- **Commit:** `feat(materials): acessa tipos e rolos no Supabase [T006]`
- **Arquivos alterados:** `src/core/errors/AppError.ts`, `src/core/errors/errorMapper.test.ts`, `src/core/errors/errorMapper.ts`, `src/features/materials/data/mappers.test.ts`, `src/features/materials/data/materialTypeDatasource.ts`, `src/features/materials/data/materialTypeMapper.ts`, `src/features/materials/data/materialTypeRepository.ts`, `src/features/materials/data/page.ts`, `src/features/materials/data/repositories.test.ts`, `src/features/materials/data/rollDatasource.ts`, `src/features/materials/data/rollMapper.ts`, `src/features/materials/data/rollRepository.ts`, `src/testing/materials/fakeServer.ts`, `src/testing/materials/msw.ts`
- **Evidências:** Red por módulos inexistentes; depois `lint`, `typecheck`, `format:check` e `test` ok. A troca para `MISSING_REFERENCE` ficou em `asMissingReference` (errorMapper), usada só pelos repositórios que gravam; `data/page.ts` concentra a paginação dos dois repositórios.

## T007 — Lista e cadastra tipos de material

- **Status:** Concluída
- **Objetivo:** Ver os tipos e criar novos, com ou sem custo padrão.
- **Referências:** RF-005-01, RF-005-02, RF-005-07, RN-005-08, CA-005-09, spec §7; plan §5 e §6
- **Dependências:** T006
- **Arquivos:** `src/features/materials/presentation/{materialKeys.ts,MaterialsNav.tsx,types/*}`, `src/app/router.tsx` e testes
- **Conclusão:**
  - `/materials/types` e `/materials/types/new` funcionam; `/materials` continua em construção até a T010.
  - Custo vazio aparece como `—`, nunca zero.
- **Testes:** Integração dos quatro estados, busca, ordenação e cartões no celular; criação com custo vazio, zero e com 6 casas; nome vazio e repetido; envio duplo; falha de rede; saída sem salvar.
- **Commit:** `feat(materials): lista e cadastra tipos de material [T007]`
- **Arquivos alterados:** `src/app/router.tsx`, `src/features/materials/presentation/MaterialsNav.tsx`, `src/features/materials/presentation/materialKeys.ts`, `src/features/materials/presentation/types/MaterialTypeForm.tsx`, `src/features/materials/presentation/types/MaterialTypeListPage.test.tsx`, `src/features/materials/presentation/types/MaterialTypeListPage.tsx`, `src/features/materials/presentation/types/NewMaterialTypePage.test.tsx`, `src/features/materials/presentation/types/NewMaterialTypePage.tsx`, `src/features/materials/presentation/types/materialTypeColumns.tsx`, `src/features/materials/presentation/types/schema.ts`, `src/features/materials/presentation/types/useMaterialTypes.ts`, `src/testing/materials/app.ts`
- **Evidências:** Red: 17 falhas; depois `lint`, `typecheck`, `format:check` e `test` ok. O formulário já nasce pronto para a edição da T008; o detalhe de destino após salvar chega nela.

## T008 — Consulta, edita e exclui tipos

- **Status:** Concluída
- **Objetivo:** Manter o custo padrão e retirar tipos sem uso.
- **Referências:** RF-005-02, RF-005-07, RF-005-09, RN-005-09, RN-005-10, CA-005-08, CA-005-12; plan §5 e §6
- **Dependências:** T007
- **Arquivos:** `src/features/materials/presentation/types/*`, `src/app/router.tsx` e testes
- **Conclusão:**
  - O custo copiado de um rolo aparece na edição com todas as casas e não muda ao salvar só o nome.
  - Tipo em uso mostra a mensagem da spec, sem oferecer arquivamento.
- **Testes:** Integração de detalhe com e sem custo, "Sistema" como autor, identificador inválido e inexistente, edição, conflito com as duas opções, registro excluído durante a edição, confirmação e cancelamento da exclusão, exclusão em uso e volta à lista atualizada.
- **Commit:** `feat(materials): consulta, edita e exclui tipos de material [T008]`
- **Arquivos alterados:** `src/app/router.tsx`, `src/features/materials/presentation/types/useMaterialTypes.ts`, `src/features/materials/presentation/types/EditMaterialTypePage.tsx`, `src/features/materials/presentation/types/MaterialTypeActions.tsx`, `src/features/materials/presentation/types/MaterialTypeDetailPage.test.tsx`, `src/features/materials/presentation/types/MaterialTypeDetailPage.tsx`
- **Evidências:** `lint`, `typecheck`, `format:check` e `test` ok. Neste passo, testes e telas foram escritos no mesmo comando: não houve execução vermelha separada.

## T009 — Avisa em Impressoras quando um tipo foi excluído

- **Status:** Concluída
- **Objetivo:** Explicar a falha ao salvar a potência de um tipo que não existe mais.
- **Referências:** RF-005-11, CA-005-13; plan §1, §4 e §6 (Formulário da impressora); D42 e D43
- **Dependências:** T007
- **Arquivos:** `src/features/printers/{domain,data,presentation}/*`, `src/testing/printers/fakeServer.ts` e testes
- **Conclusão:**
  - Impressoras usa `useMaterialTypes` e `MaterialTypeOption` de `features/materials`; `listMaterialTypes` e a chave antiga deixam de existir.
  - A mensagem cita o tipo, e apagar a potência dele permite salvar.
- **Testes:** Integração do tipo excluído na criação e na edição, com os demais valores mantidos e nova gravação aceita; os testes da 004 passando, com `listMaterialTypes` provado agora em `materials`.
- **Commit:** `fix(printers): explica quando o tipo de material foi excluído [T009]`
- **Arquivos alterados:** `src/features/materials/presentation/types/useMaterialTypes.ts`, `src/features/printers/data/printerDatasource.ts`, `src/features/printers/data/printerRepository.test.ts`, `src/features/printers/data/printerRepository.ts`, `src/features/printers/domain/PrinterRepository.ts`, `src/features/printers/domain/entities.ts`, `src/features/printers/presentation/EditPrinterPage.tsx`, `src/features/printers/presentation/NewPrinterPage.tsx`, `src/features/printers/presentation/PrinterForm.tsx`, `src/features/printers/presentation/PrinterFormFields.tsx`, `src/features/printers/presentation/printerKeys.ts`, `src/features/printers/presentation/schema.ts`, `src/features/printers/presentation/usePrinters.ts`, `src/shared/lib/useRecordForm.ts`, `src/testing/printers/fakeServer.ts`, `src/features/printers/presentation/PrinterMissingType.test.tsx`
- **Evidências:** Red: 2 falhas do CA-005-13; depois `lint`, `typecheck`, `format:check` e `test` ok. `useRecordForm` ganhou `describe`, para a tela dar o próprio texto a um erro. Nos testes da 004, saiu só o caso de `listMaterialTypes`, coberto agora em `materials` (T006).

## T010 — Lista os rolos

- **Status:** Concluída
- **Objetivo:** Encontrar rolos e comparar custos.
- **Referências:** RF-005-03, RF-005-04, CA-005-02, RNF-005-01, spec §7; plan §5 e §6
- **Dependências:** T008
- **Arquivos:** `src/features/materials/presentation/rolls/*`, `src/app/{router.tsx,routes.test.tsx}`, `tests/e2e/fakeSupabase.ts` e testes
- **Conclusão:**
  - Abre com os não arquivados, do cadastro mais recente ao mais antigo; filtros no endereço.
  - `/materials` deixa de mostrar "Em construção"; "Ver rolos" do tipo abre a lista filtrada, com arquivados.
  - "Novo rolo" aponta para `/materials/new`, criado na T011.
- **Testes:** Integração dos quatro estados, "Nenhum rolo ativo", busca, filtros por tipo e situação, filtro de tipo inválido no endereço, falha ao carregar os tipos, cada ordenação, dois rolos de PLA com preços diferentes e cartões no celular; `navigation.spec.ts` passando.
- **Commit:** `feat(materials): lista rolos com busca e filtros [T010]`
- **Arquivos alterados:** `src/app/router.tsx`, `src/app/routes.test.tsx`, `tests/e2e/fakeSupabase.ts`, `src/features/materials/presentation/rolls/RollListPage.test.tsx`, `src/features/materials/presentation/rolls/RollListPage.tsx`, `src/features/materials/presentation/rolls/rollColumns.tsx`, `src/features/materials/presentation/rolls/useRolls.ts`
- **Evidências:** `lint`, `typecheck`, `format:check`, `test` e `playwright test` (27) ok. O título da lista é "Materiais" (nome da área, exigido pelo `navigation.spec.ts`); "Rolos" é a aba. Testes e telas escritos no mesmo comando, sem execução vermelha separada.

## T011 — Cadastra rolos

- **Status:** Concluída
- **Objetivo:** Registrar uma compra vendo o custo enquanto digita.
- **Referências:** RF-005-05, RF-005-06, RF-005-10, RF-005-11, RN-005-01, RN-005-02, RN-005-12, CA-005-01, CA-005-03, CA-005-10, CA-005-13; plan §6
- **Dependências:** T010
- **Arquivos:** `src/features/materials/presentation/{rolls,types}/*`, `src/app/router.tsx` e testes
- **Conclusão:**
  - Enter na janela de novo tipo cria só o tipo; não envia o rolo.
  - O tipo novo fica selecionado e permanece se o rolo for cancelado.
  - Depois de salvar, vai a `/materials/:id`, criado na T012.
- **Testes:** Unitários do schema, com cada mensagem da spec §7; integração do custo ao digitar com e sem frete, peso zero, preço zero, data incompleta e futura, tipo criado na hora, tipo repetido na janela, tipo excluído ao salvar, envio duplo, falha de rede, falha ao carregar os tipos e saída sem salvar.
- **Commit:** `feat(materials): cadastra rolos com custo ao digitar [T011]`
- **Arquivos alterados:** `src/app/router.tsx`, `src/features/materials/presentation/rolls/CostPreview.tsx`, `src/features/materials/presentation/rolls/NewRollPage.test.tsx`, `src/features/materials/presentation/rolls/NewRollPage.tsx`, `src/features/materials/presentation/rolls/RollForm.tsx`, `src/features/materials/presentation/rolls/RollFormFields.tsx`, `src/features/materials/presentation/rolls/schema.test.ts`, `src/features/materials/presentation/rolls/schema.ts`, `src/features/materials/presentation/types/NewTypeDialog.tsx`
- **Evidências:** `lint`, `typecheck`, `format:check` e `test` ok. Testes e telas escritos no mesmo comando, sem execução vermelha separada.

## T012 — Consulta, edita e duplica rolos

- **Status:** Concluída
- **Objetivo:** Corrigir uma compra e repetir outra parecida.
- **Referências:** RF-005-05, RF-005-06, RN-005-11, CA-005-11; plan §5 e §6
- **Dependências:** T011
- **Arquivos:** `src/features/materials/presentation/rolls/*`, `src/app/router.tsx` e testes
- **Conclusão:**
  - A cópia de um rolo arquivado nasce ativa.
  - Duplicar não altera o original.
- **Testes:** Integração do detalhe com e sem campos opcionais, identificador inválido e inexistente (também em `?from=`), edição, conflito com as duas opções, registro excluído durante a edição, duplicação com data em branco e de rolo arquivado.
- **Commit:** `feat(materials): consulta, edita e duplica rolos [T012]`
- **Arquivos alterados:** `src/app/router.tsx`, `src/features/materials/presentation/rolls/NewRollPage.tsx`, `src/features/materials/presentation/rolls/useRolls.ts`, `src/features/materials/presentation/rolls/EditRollPage.tsx`, `src/features/materials/presentation/rolls/RollActions.tsx`, `src/features/materials/presentation/rolls/RollDetailPage.test.tsx`, `src/features/materials/presentation/rolls/RollDetailPage.tsx`, `src/features/materials/presentation/rolls/RollDetails.tsx`
- **Evidências:** `lint`, `typecheck`, `format:check` e `test` ok. Testes e telas escritos no mesmo comando, sem execução vermelha separada.

## T013 — Arquiva, exclui e copia o custo do rolo

- **Status:** Concluída
- **Objetivo:** Retirar rolos de uso e definir o custo padrão a partir de uma compra.
- **Referências:** RF-005-07 a RF-005-09, RN-005-04, RN-005-11, CA-005-05, CA-005-07; plan §4 a §6
- **Dependências:** T012
- **Arquivos:** `src/features/materials/presentation/rolls/*` e testes
- **Conclusão:**
  - A confirmação mostra o custo atual e o novo, e grava o valor mostrado.
  - Exclusão recusada por uso oferece "Arquivar", salvo se já arquivado.
- **Testes:** Integração de cada confirmação e cancelamento; cópia em tipo com e sem custo, com o mesmo custo e com o tipo alterado por outra pessoa; edição posterior do rolo sem efeito no custo padrão; reativação; exclusão em uso seguida de arquivamento; registro já excluído; volta à lista atualizada.
- **Commit:** `feat(materials): arquiva rolos e copia o custo padrão [T013]`
- **Arquivos alterados:** `src/features/materials/presentation/rolls/RollActions.tsx`, `src/features/materials/presentation/rolls/RollActions.test.tsx`, `src/features/materials/presentation/rolls/useRollAction.ts`
- **Evidências:** `lint`, `typecheck`, `format:check` e `test` ok. A frase "Este já é o custo padrão" fica abaixo da linha de ações. Testes e telas escritos no mesmo comando, sem execução vermelha separada.

## T014 — Prova os critérios de ponta a ponta e documenta

- **Status:** Concluída
- **Objetivo:** Comprovar o fluxo com navegador, imagem e banco reais.
- **Referências:** CA-005-01, CA-005-06 a CA-005-08, CA-005-10, CA-005-13, RNF-005-01, RNF-005-02; plan §8, §9 e §11; P16
- **Dependências:** T009, T013
- **Arquivos:** `tests/e2e/materials.spec.ts`, `tests/docker/materials.test.ts`, `README.md`, `docs/sdd/constitution.md`, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`, `spec.md`
- **Conclusão:**
  - Dois usuários reais editam o mesmo rolo, e o segundo recebe o aviso de conflito.
  - A cópia do rolo de 750 g e R$ 100,00 chega ao banco como `133.333333`.
  - P16 verificada e registrada.
  - O teste Docker remove o que criou e não altera os tipos iniciais nem a A1 Mini.
  - A constituição registra `DateInput`, `WeightInput`, as peças comuns e `MISSING_REFERENCE`.
  - O README descreve Materiais e a necessidade de `db migrate`.
  - Status alterado para `in_validation`.
- **Testes:** Playwright: cadastro só por teclado com tipo criado na hora, filtro após atualizar, gravação sem rede e 360 px sem rolagem lateral. Execução completa de `lint`, `typecheck`, `format:check`, `test`, `test:db`, `db:lint`, `test:e2e`, `test:docker` e `build`.
- **Commit:** `test(materials): valida materiais e documenta o uso [T014]`
- **Arquivos alterados:** `README.md`, `docs/sdd/constitution.md`, `docs/sdd/index.md`, `docs/sdd/project/architecture.md`, `tests/e2e/fakeSupabase.ts`, `tests/docker/materials.test.ts`, `tests/e2e/materials.spec.ts`
- **Evidências:** `db:reset`, `db:lint` (sem erros), `test:db` (212), `db:types`, `lint`, `typecheck`, `format:check`, `test` (858), `test:e2e` (32), `test:docker` (49) e `build` ok. O Playwright achou um bug no `DateInput` (data pela metade virava vazia), corrigido no commit `fix(ui)`. O `fakeSupabase` passou a responder `.single()` como o PostgREST. P16 verificada.

## Rastreabilidade

| Requisito | Tarefas | Requisito | Tarefas |
| --- | --- | --- | --- |
| RF-005-01 | T003, T007 | RF-005-07 | T003, T006, T007, T008, T013 |
| RF-005-02 | T003, T006, T007, T008 | RF-005-08 | T004, T006, T013 |
| RF-005-03 | T006, T010 | RF-005-09 | T004, T006, T008, T013 |
| RF-005-04 | T004, T006, T010 | RF-005-10 | T011 |
| RF-005-05 | T006, T011, T012 | RF-005-11 | T006, T009, T011 |
| RF-005-06 | T001, T011, T012 | RNF-005-01 | T010, T014 |
| RN-005-01 | T005, T011 | RNF-005-02 | T001, T006, T014 |
| RN-005-02 | T001, T004, T005, T011 | RN-005-08 | T003, T007 |
| RN-005-03 | T005 | RN-005-09 | T003, T008 |
| RN-005-04 | T005, T013 | RN-005-10 | T003, T004, T008 |
| RN-005-05, RN-005-06 | 008 | RN-005-11 | T004, T012, T013 |
| RN-005-07 | Nenhuma: nada a construir | RN-005-12 | T011 |

| Critério | Tarefas | Critério | Tarefas |
| --- | --- | --- | --- |
| CA-005-01 | T005, T011, T014 | CA-005-08 | T003, T008, T014 |
| CA-005-02 | T004, T010; escolha na 008 | CA-005-09 | T003, T007 |
| CA-005-03 | T004, T011 | CA-005-10 | T001, T004, T011, T014 |
| CA-005-04 | 008 | CA-005-11 | T012 |
| CA-005-05 | T004, T013; vínculo na 008 | CA-005-12 | T003, T008 |
| CA-005-06 | T005, T014 | CA-005-13 | T009, T011, T014 |
| CA-005-07 | T005, T013, T014 | | |

RN-005-05, RN-005-06 e CA-005-04 não têm tarefa aqui: dependem de simulações, que ainda não existem.
