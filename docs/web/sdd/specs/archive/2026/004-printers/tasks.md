# Tarefas — 004

**Status final:** `completed` · **Concluída e arquivada em:** 23/12/2026, depois da reexecução das validações pelo `spec-react-archive`. Os caminhos em `specs/active/` citados nas tarefas são históricos.

**Validação do arquivamento (23/12/2026):** `format:check`, `lint`, `typecheck` e `build` sem falhas; `test` 692/692; `test:e2e` 27/27; `test:docker` 42/42. Depois de `supabase db reset` no local: `db:lint` sem erros, `test:db` 160/160 e tipos gerados iguais aos versionados.

**Ressalvas**

- CA-004-04, CA-004-05 e CA-004-06 foram provados só na parte prevista na spec §9; o uso em simulação fica para a 008, e o vínculo com produtos, para a 010.
- CA-004-07 e RN-004-05 não foram verificados: dependem de simulações, produtos e vendas, que ainda não existem (008, 010 e 011).
- As migrations das specs 003 e 004 não foram conferidas no projeto hospedado.
- A 360 px, o título "Impressoras" aparece cortado no cabeçalho, sem rolagem lateral. Aceito pelo usuário como ressalva em 23/12/2026.

Um commit por tarefa, na branch `feat/004-printers`. Status possíveis: Pendente, Em andamento, Bloqueada e Concluída. Registre em cada tarefa os arquivos alterados, os comandos executados e os resultados.

Toda tarefa termina com `lint`, `typecheck`, `format:check` e `test` sem falhas. Tarefa com migration também exige `db:reset`, `db:lint`, `test:db` e `db:types`.

## T001 — Prepara cálculo decimal, limites e formatos

- **Status:** Concluída
- **Objetivo:** Comparar, somar e dividir sem ponto flutuante e validar os novos campos.
- **Referências:** RF-004-03, RN-004-09, RNF-004-02, spec §4 e §7 (Formatos); plan §3, §6, §9 e §10
- **Dependências:** nenhuma
- **Arquivos:** `src/core/{decimal,decimalMath}.ts`, `src/shared/lib/{fieldSchemas,format}.ts`, `src/shared/ui/power-input.tsx`, testes, `eslint.config.js`, `package.json`, `package-lock.json`, `docs/sdd/project/architecture.md`
- **Conclusão:**
  - 2400 ÷ 6000 dá 0,4 exato, e 2000 ÷ 6000 é exibido como `R$ 0,3333/h`.
  - Só `decimalMath.ts` pode importar `decimal.js`.
  - `decimalField` sem as opções novas se comporta como antes.
  - D37 a D40, P13 e P14 registradas.
- **Testes:** Unitários de divisão, comparação e soma com valores além da precisão de `number`; "maior que zero", limite máximo e "Use um número inteiro."; formatos com zero e vazio; regra de lint.
- **Commit:** `feat(core): calcula com decimais exatos e valida limites [T001]`
- **Evidência:** Criados `core/decimalMath.ts` e `shared/ui/power-input.tsx`; `decimalField` ganhou `positive`, `integer` e `max`; formatos de potência, horas e custo por hora; regra de lint; `decimal.js` 10.6.0. A mensagem de número inteiro ficou em `fieldSchemas.ts` (`core/decimal.ts` não mudou). `lint`, `typecheck`, `format:check` sem falhas; `test`: 560 passando.

## T002 — Cria os tipos de material

- **Status:** Concluída
- **Objetivo:** PLA, PETG, ABS e TPU disponíveis para a potência por tipo.
- **Referências:** RF-004-10, spec §3; plan §2.1 e §2.4
- **Dependências:** nenhuma
- **Arquivos:** `supabase/migrations/<timestamp>_create_material_types.sql`, `supabase/tests/06_material_types.test.sql`, `src/infrastructure/supabase/database.types.ts`
- **Conclusão:**
  - Os quatro tipos existem sem autor.
  - Usuário ativo lê e não grava; `anon` e conta desativada não leem.
- **Testes:** pgTAP de dados iniciais, nome repetido com outra caixa, nome vazio ou com espaços nas pontas e acesso permitido e negado por operação; `02_security_guard` passando.
- **Commit:** `feat(database): cria os tipos de material iniciais [T002]`
- **Evidência:** Criadas a migration `20261223234641_create_material_types.sql` e `06_material_types.test.sql` (15 testes); `database.types.ts` regenerado. `db:reset`, `db:lint` (sem erros), `test:db` (83 passando, inclui `02_security_guard`), `lint`, `typecheck`, `format:check`, `test` (560).

## T003 — Cria as impressoras no banco

- **Status:** Concluída
- **Objetivo:** Integridade, permissões e gravação atômica garantidas pelo banco.
- **Referências:** RF-004-05 a RF-004-10, RN-004-06 a RN-004-08, RNF-004-03, CA-004-01, CA-004-03, CA-004-06, CA-004-08 a CA-004-10; plan §2; P13
- **Dependências:** T002
- **Arquivos:** `supabase/migrations/<timestamp>_create_printers.sql`, `supabase/tests/07_printers.test.sql`, `tests/docker/dbMigrate.test.ts`, `src/infrastructure/supabase/database.types.ts`, `docs/sdd/project/architecture.md`
- **Conclusão:**
  - A A1 Mini nasce com os consumos da spec, incompleta, padrão e sem autor.
  - Erro em uma potência por tipo desfaz toda a gravação.
  - P13 verificada contra o Supabase local e registrada.
- **Testes:**
  - pgTAP de cada constraint, das oito combinações de completude e da potência máxima contra a padrão e contra as por tipo;
  - acesso permitido e negado nas duas tabelas e nas três funções;
  - `CF001`, `CF002`, troca de padrão, recusa de arquivada como padrão e reativação com nome repetido;
  - aviso de estimativa mantido ao mudar outro campo e removido ao mudar uma potência;
  - exclusão recusada por tabela de teste com `on delete restrict`, e aceita sem ela;
  - `dbMigrate`: aplicar de novo não recria nem desfaz edição.
- **Commit:** `feat(database): cria impressoras com gravação atômica [T003]`
- **Evidência:** Criadas a migration `20261224000050_create_printers.sql` e `07_printers.test.sql` (77 testes); caso CA-004-10 em `dbMigrate.test.ts`; `database.types.ts` regenerado. `db:reset`, `db:lint` (sem erros), `test:db` (160), `dbMigrate.test.ts` (5), `lint`, `typecheck`, `format:check`, `test` (560). P13 verificada com `supabase-js` no local e registrada.

## T004 — Define as regras de impressora

- **Status:** Concluída
- **Objetivo:** Regras puras, reaproveitáveis pela 008.
- **Referências:** RF-004-03, RF-004-04, RN-004-01 a RN-004-04, RN-004-09, CA-004-02, CA-004-05; plan §3
- **Dependências:** T001
- **Arquivos:** `src/features/printers/domain/{entities,PrinterRepository,printerRules}.ts` e testes
- **Conclusão:**
  - Nenhum arquivo importa React, Supabase ou código de tela.
  - Potência máxima e standby não participam da sugestão.
- **Testes:** Unitários das oito combinações de completude; valor zero como informado; R$ 2.400,00 ÷ 6.000 h; PETG sugere 75 W; tipo sem potência usa a padrão; pesos somados por tipo; empate; lista vazia; nenhuma potência.
- **Commit:** `feat(printers): define regras de depreciação e potência [T004]`
- **Evidência:** Criados `domain/entities.ts`, `PrinterRepository.ts`, `printerRules.ts` e `printerRules.test.ts`. Testes falharam antes da implementação; depois, `lint`, `typecheck`, `format:check`, `test` sem falhas.

## T005 — Acessa as impressoras no Supabase

- **Status:** Concluída
- **Objetivo:** Repositório que devolve entidades e erros da aplicação.
- **Referências:** RF-004-01, RF-004-02, RF-004-05 a RF-004-08, RNF-004-02; plan §4
- **Dependências:** T003, T004
- **Arquivos:** `src/features/printers/data/*.ts`, `src/testing/printers/fakeServer.ts` e testes
- **Conclusão:**
  - Nenhuma linha crua sai de `data/`.
  - O servidor simulado repete as regras do banco usadas nas telas: versão, nome repetido, uso e padrão única.
- **Testes:** Unitários do mapper; repositório com MSW: filtros, ordenação, página além do fim, busca com `%`, `_`, `,` e aspas, decimal enviado como texto e cada erro da tabela do plano §4.
- **Commit:** `feat(printers): acessa impressoras no Supabase [T005]`
- **Evidência:** Criados `data/printerMapper.ts`, `printerDatasource.ts`, `printerRepository.ts` e testes; `src/testing/printers/fakeServer.ts` e `msw.ts` (ajudante do MSW, separado para o servidor simulado servir também ao Playwright). `lint`, `typecheck`, `format:check`; `test`: 624 passando.

## T006 — Lista as impressoras

- **Status:** Concluída
- **Objetivo:** Encontrar impressoras e ver o que falta em cada uma.
- **Referências:** RF-004-01, RF-004-04, RF-004-08, RNF-004-01, spec §7; plan §5 e §6
- **Dependências:** T005
- **Arquivos:** `src/features/printers/presentation/{printerKeys,usePrinters}.ts`, `PrinterListPage.tsx`, `src/shared/ui/data-table.tsx`, `src/app/{router.tsx,routes.test.tsx}`, `tests/e2e/fakeSupabase.ts` e testes
- **Conclusão:**
  - Abre só com as não arquivadas; os filtros ficam no endereço.
  - "Incompleto" informa o que falta, em texto.
  - "Nova impressora" aponta para `/printers/new`, criada na T007.
- **Testes:** Integração dos quatro estados, "Nenhuma impressora ativa", busca, filtros, ordenação, marcas e cartões no celular; `navigation.spec.ts` passando.
- **Commit:** `feat(printers): lista impressoras com busca e filtros [T006]`
- **Evidência:** Criados `PrinterListPage.tsx`, `printerColumns.tsx`, `PrinterFilter.tsx`, `PrinterBadge.tsx`, `labels.ts`, `printerKeys.ts`, `usePrinters.ts`, testes e `src/testing/printers/app.ts`; `DataTable` ganhou `emptyTitle`; rota `/printers`; `routes.test.tsx` e `fakeSupabase.ts` atualizados. `lint`, `typecheck`, `format:check`; `test`: 635; `navigation.spec.ts`: 3 passando.

## T007 — Cadastra impressoras

- **Status:** Concluída
- **Objetivo:** Criar uma impressora, completa ou não.
- **Referências:** RF-004-02 a RF-004-04, RN-004-01, CA-004-02 a CA-004-04, CA-004-08, CA-003-02; plan §6
- **Dependências:** T006
- **Arquivos:** `src/features/printers/presentation/{schema.ts,PrinterForm.tsx,DepreciationPreview.tsx,NewPrinterPage.tsx}`, `src/app/router.tsx` e testes
- **Conclusão:**
  - Só o nome é exigido para salvar.
  - A depreciação acompanha a digitação e nunca mostra zero por falta de dado.
  - Depois de salvar, vai a `/printers/:id`, criado na T008.
- **Testes:** Unitários do schema, com cada mensagem da spec §7; integração de depreciação ao digitar, vida útil zero, máxima menor que a de um tipo, nome repetido, envio duplo, falha de rede, falha ao carregar os tipos e saída sem salvar.
- **Commit:** `feat(printers): cadastra impressoras com depreciação ao digitar [T007]`
- **Evidência:** Criados `schema.ts`, `PrinterForm.tsx`, `PrinterFormFields.tsx`, `PrinterDecimalField.tsx`, `DepreciationPreview.tsx`, `DepreciationValue.tsx`, `QueryState.tsx`, `NewPrinterPage.tsx`, `shared/ui/textarea.tsx` e testes; rota `/printers/new`. `lint`, `typecheck`, `format:check`, `build`; `test`: 666 passando.

## T008 — Consulta, edita e define a padrão

- **Status:** Concluída
- **Objetivo:** Completar a A1 Mini e escolher a impressora padrão.
- **Referências:** RF-004-02, RF-004-04, RF-004-07, RF-004-09, RN-004-06, RN-004-08, CA-004-09; plan §1, §5 e §6
- **Dependências:** T007
- **Arquivos:** `src/features/printers/presentation/{PrinterDetailPage,EditPrinterPage,PrinterActions}.tsx`, `src/shared/ui/not-found.tsx`, `src/app/router.tsx`, `src/testing/sample/SamplePages.tsx` e testes
- **Conclusão:**
  - `NotFoundPage` sai de `src/app/` sem mudar o comportamento.
  - O detalhe mostra pendências, estimativas, manutenção geral e autoria.
  - A edição não perde potência de tipo que não esteja na lista carregada.
- **Testes:** Integração de detalhe completo e incompleto, "Sistema" como autor, identificador inválido e inexistente, edição, conflito com as duas opções, registro excluído durante a edição, troca de padrão e conflito ao trocar.
- **Commit:** `feat(printers): consulta, edita e define a impressora padrão [T008]`
- **Evidência:** Criados `PrinterDetailPage.tsx`, `PrinterDetails.tsx`, `PrinterActions.tsx`, `PrinterNotFound.tsx`, `EditPrinterPage.tsx` e testes; rotas `/printers/:id` e `/printers/:id/edit`; `NotFoundPage` movida para `shared/ui/not-found.tsx`. O formulário de edição aberto não é fechado por refetch (um registro excluído aparece ao salvar). `lint`, `typecheck`, `format:check`, `build`; `test`: 681 passando.

## T009 — Arquiva, reativa e exclui

- **Status:** Concluída
- **Objetivo:** Retirar impressoras de uso sem perder histórico.
- **Referências:** RF-004-05, RF-004-06, RN-004-06 a RN-004-08, CA-004-06, CA-004-09; plan §2.3, §4 e §6
- **Dependências:** T008
- **Arquivos:** `src/features/printers/presentation/{PrinterActions.tsx,usePrinters.ts}` e testes
- **Conclusão:**
  - Arquivar e excluir pedem confirmação com nome e consequência; na padrão, avisam que o sistema fica sem padrão.
  - Exclusão recusada por uso oferece "Arquivar", salvo se já arquivada.
- **Testes:** Integração de cada confirmação e cancelamento, reativação com nome repetido, exclusão em uso seguida de arquivamento, conflito, registro já excluído e volta à lista atualizada.
- **Commit:** `feat(printers): arquiva, reativa e exclui impressoras [T009]`
- **Evidência:** `PrinterActions.tsx` passou a arquivar, reativar e excluir; criado `ActionFailure.tsx`; `usePrinterAction` em `usePrinters.ts`; `PrinterActions.test.tsx`. `lint`, `typecheck`, `format:check`, `build`; `test`: 691 passando.

## T010 — Prova os critérios de ponta a ponta e documenta

- **Status:** Concluída
- **Objetivo:** Comprovar o fluxo com navegador, imagem e banco reais.
- **Referências:** CA-004-01, CA-004-04, CA-003-02 a CA-003-06, RNF-004-01; plan §8, §9 e §11; P14
- **Dependências:** T009
- **Arquivos:** `tests/e2e/printers.spec.ts`, `tests/docker/printers.test.ts`, `README.md`, `docs/sdd/constitution.md`, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`, `spec.md`
- **Conclusão:**
  - Dois usuários reais editam a mesma impressora, e o segundo recebe o aviso de conflito.
  - `1234,5` no valor de aquisição chega ao banco como `1234.50`.
  - P14 verificada na imagem e registrada.
  - O teste Docker remove o que criou e não altera a A1 Mini.
  - A constituição registra que `rpc` devolve o `id` e que decimais se calculam por `decimalMath`.
  - O README descreve as impressoras e a necessidade de `db migrate`.
  - Status alterado para `in_validation`.
- **Testes:** Playwright: cadastro só por teclado, filtro após atualizar, gravação sem rede e 360 px sem rolagem lateral. Execução completa de `lint`, `typecheck`, `format:check`, `test`, `test:db`, `db:lint`, `test:e2e`, `test:docker` e `build`.
- **Commit:** `test(printers): valida o cadastro de impressoras e documenta o uso [T010]`
- **Evidência:** Criados `tests/e2e/printers.spec.ts` (5 testes) e `tests/docker/printers.test.ts` (6 testes); README, constituição, arquitetura, índice e spec atualizados; status `in_validation`. `lint`, `typecheck`, `format:check`, `test` (692), `test:db` (160), `db:lint` (sem erros), `test:e2e` (27), `test:docker` (42), `build`. P14 verificada na imagem. Restauração manual do backup testada no local: dados voltam; autoria, datas e versão não (P12). A correção do formulário de edição entrou no commit `fix` anterior. Limitação visual: a 360 px o título "Impressoras" do cabeçalho aparece cortado.

## Rastreabilidade

| Requisito | Tarefas | Requisito | Tarefas |
| --- | --- | --- | --- |
| RF-004-01 | T005, T006 | RF-004-06 | T003, T005, T009 |
| RF-004-02 | T005, T007, T008 | RF-004-07 | T003, T005, T008 |
| RF-004-03 | T001, T004, T007 | RF-004-08 | T003, T005, T006 |
| RF-004-04 | T004, T006, T007, T008 | RF-004-09 | T003, T008 |
| RF-004-05 | T003, T005, T009 | RF-004-10 | T002, T003 |
| RN-004-01 | T004, T007 | RN-004-06 | T003, T008, T009 |
| RN-004-02 | T004 | RN-004-07 | T003, T009 |
| RN-004-03 | T004 | RN-004-08 | T003, T008, T009 |
| RN-004-04 | T004 | RN-004-09 | T001, T004 |
| RN-004-05 | 008, 010 e 011 | RNF-004-01 | T006, T010 |
| RNF-004-02 | T001, T005 | RNF-004-03 | T003 |

| Critério | Tarefas | Critério | Tarefas |
| --- | --- | --- | --- |
| CA-004-01 | T003, T010 | CA-004-08 | T003, T007 |
| CA-004-02 | T004, T007 | CA-004-09 | T003, T008, T009 |
| CA-004-03 | T003, T007 | CA-004-10 | T003 |
| CA-004-04 | T007, T010; uso na 008 | CA-003-02 | T007, T010 |
| CA-004-05 | T004; tela na 008 | CA-003-03 | T006, T010 |
| CA-004-06 | T003, T009; vínculo na 008 | CA-003-04 | T008, T010 |
| CA-004-07 | 008 | CA-003-05, CA-003-06 | T010 |

RN-004-05 e CA-004-07 não têm tarefa aqui: dependem de simulações, produtos e vendas, que ainda não existem.
