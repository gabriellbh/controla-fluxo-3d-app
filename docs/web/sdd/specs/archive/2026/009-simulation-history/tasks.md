# Tarefas — 009

**Status final:** `completed` · **Concluída e arquivada em:** 24/12/2026, depois da reexecução das validações pelo `spec-react-archive`.

**Validação do arquivamento (24/12/2026, sobre `91ab807`):** `format:check`, `lint`, `typecheck`, `build` e `db:lint` sem falhas; `test` 1628/1628 em 5 execuções seguidas; `test:e2e` 46/46; `test:docker` 68/68; pgTAP de segurança e simulações 139/139; tipos gerados iguais aos versionados. Na primeira rodada (`a79acee`), depois de `supabase db reset` no local, `test:db` completo 435/435; o SQL não mudou desde então. Nenhum teste desabilitado.

**Devoluções antes do arquivamento:** duas, ambas só de teste e registradas na T013: a espera do aviso no `CA-009-19` e a instabilidade de `npm run test` com a máquina carregada.

**Ressalvas**

- A migration desta spec não foi aplicada nem conferida no projeto hospedado, como as das specs 003 a 006 e 008.
- A P20 (número emendado ao digitar em campo decimal preenchido) continua aberta. O usuário decidiu em 24/12/2026 que ela não bloqueia esta spec.

Requisitos em [`spec.md`](spec.md) e projeto em [`plan.md`](plan.md).

Um commit por tarefa, na branch `feat/009-simulation-history`, criada a partir do estado em que a 008 foi arquivada. Status possíveis: Pendente, Em andamento, Bloqueada e Concluída. Registre em cada tarefa os arquivos alterados, os comandos executados e os resultados.

Toda tarefa termina com `lint`, `typecheck`, `format:check` e `test` sem falhas. Tarefa com migration também exige `db:reset`, `db:lint`, `test:db` e `db:types`.

Nenhuma tarefa mostra botão ou link para algo que ainda não funciona.

## T001 — Libera edição e exclusão no banco

- **Status:** Concluída
- **Arquivos alterados:** `supabase/migrations/20261224200000_edit_simulations.sql`, `supabase/tests/11_simulations.test.sql`, `supabase/tests/12_edit_simulations.test.sql`, `database.types.ts`, `architecture.md`, `index.md`
- **Evidência:** Red: `test:db` falhou em `11` e `12` por falta de `grant`. Green: `db:reset`; `test:db` → 435 testes, PASS; `db:lint` sem erros; `db:types` atualizado; `lint`, `typecheck`, `format:check` e `test` sem falhas. P19 verificada com `supabase-js` no local.
- **Objetivo:** Editar e excluir simulações com a proteção no banco.
- **Referências:** RF-009-04, RF-009-07, RF-009-09, RN-009-01, RN-009-13 a RN-009-16, CA-009-14 a CA-009-17, CA-009-21, spec §3; plan §3, §9, D59 e P19
- **Dependências:** nenhuma
- **Arquivos:** `supabase/migrations/<timestamp>_edit_simulations.sql`, `supabase/tests/11_simulations.test.sql`, `supabase/tests/12_edit_simulations.test.sql`, `src/infrastructure/supabase/database.types.ts`, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`
- **Conclusão:**
  - `update_simulation` grava simulação e materiais ou nada, e não muda a situação.
  - Em `11_simulations.test.sql` só mudam as verificações que a D55 impunha.
  - P19 resolvida com `supabase-js` contra o banco local, ou trocada pela alternativa do plano.
  - D59 a D62, P18, P19 e a nota da P12 sobre `updated_at` registradas; D55 marcada como substituída pela D59.
  - Status da 009 alterado para `in_progress` no índice.
- **Testes:** pgTAP de edição de todas as colunas comparada a uma criação igual; material inválido no fim desfaz tudo; lista vazia, objeto e nulo; `CF001` e `CF002`; `status`, `id` e autoria enviados são ignorados; constraints na edição; situação nos dois sentidos; material inserido ou apagado fora da gravação recusado; exclusão com cascata e cadastros mantidos; cada operação permitida a usuário ativo e negada a `anon` e a conta desativada; `02_security_guard` passando.
- **Commit:** `feat(database): libera edição e exclusão de simulações [T001]`

## T002 — Consulta e altera simulações no Supabase

- **Status:** Concluída
- **Arquivos alterados:** `data/*`, `domain/{entities,SimulationRepository}.ts`, `useSimulations.ts`, `SimulationListPage.tsx`, opções em `features/{printers,channels}`, `core/records.ts`, `shared/lib/dates.ts`, `testing/simulations/fakeServer.ts`, `architecture.md`
- **Evidência:** Red: 37 falhas. Green: `lint`, `typecheck`, `format:check` e `test` (1465) sem falhas. P18 verificada com `supabase-js` no local.
- **Objetivo:** Repositório com filtros, várias simulações de uma vez, edição, situação e exclusão.
- **Referências:** RF-009-01, RF-009-02, RF-009-07, RF-009-09, RN-009-14, RN-009-22 a RN-009-24, CA-009-07, CA-009-18, CA-009-19, RNF-009-02, RNF-009-03; plan §5 e P18
- **Dependências:** T001
- **Arquivos:** `src/features/simulations/data/*.ts`, `src/features/simulations/domain/{entities,SimulationRepository}.ts`, `src/features/simulations/presentation/useSimulations.ts`, `src/features/{printers,channels}/{domain,data,presentation}/*`, `src/shared/lib/dates.ts`, `src/testing/{simulations,printers,settings}/*`, `docs/sdd/project/architecture.md` e testes
- **Conclusão:**
  - `setStatus` substitui `approve`, e aprovar pela tela continua funcionando.
  - Só ordenações da lista permitida chegam ao banco.
  - P18 resolvida contra o banco local, ou trocada pela alternativa do plano.
- **Testes:** Repositório com MSW: cada filtro sozinho e todos juntos, busca com `%`, `_` e `*`, ordenação e desempate, página além do fim; `getMany` na ordem pedida e com inexistente; edição, conflito, excluída e item inexistente; situação nos dois sentidos; exclusão. Unitários de `saoPauloDayStart`, incluindo 23h30 e a virada de mês e ano. Opções de impressoras e canais com arquivados.
- **Commit:** `feat(simulations): consulta com filtros e altera simulações [T002]`

## T003 — Calcula com os valores salvos

- **Status:** Concluída
- **Arquivos alterados:** `domain/{savedValues,simulate,compareChannels,snapshot,entities}.ts`, `form/{schema,readDraft}.ts`, `testing/simulations/fixtures.ts`, testes
- **Evidência:** Red: módulo inexistente. Green: `lint`, `typecheck`, `format:check` e `test` (1486) sem falhas. Ajuste de fixture: `savedLine: null` nas linhas de material de `fixtures.ts`, `issueText.test.ts` e `readDraft.test.ts`, sem mudar verificação.
- **Objetivo:** O mesmo cálculo da 008, com os valores salvos no lugar dos cadastros que não foram trocados.
- **Referências:** RF-009-04, RN-009-01 a RN-009-03, RN-009-06 a RN-009-12, RN-009-17, CA-009-08 a CA-009-10, CA-009-13; plan §1, §4 e D60
- **Dependências:** T002
- **Arquivos:** `src/features/simulations/domain/{savedValues,simulate,compareChannels,snapshot,entities}.ts`, `src/features/simulations/presentation/form/*` (só o necessário para os tipos novos) e testes
- **Conclusão:**
  - Os testes de `simulate`, `compareChannels`, `snapshot` e da nova simulação passam sem mudar verificação; ajustes de fixture para os tipos novos são registrados.
  - Nenhuma fórmula é refeita, e o `domain/` não importa React, Supabase nem código de tela.
- **Testes:** Unitários de `withSaved`: nada trocado; impressora, tipo, rolo e canal trocados e de volta ao original; canal que tinha ajustes; cada item arquivado; campo ajustado com e sem cadastro atual; potência ao mudar só o peso, trocar, incluir e remover tipo, incluir linha vazia, ajustada e com impressora arquivada; manutenção nos dois sentidos; mesmo tipo em linha salva e nova; linha removida no meio; valor da hora e margem não salvos; linha da comparação igual ao resultado de escolher o canal, inclusive o salvo.
- **Commit:** `feat(simulations): calcula com os valores salvos [T003]`

## T004 — Mantém o resultado sem mudança no cálculo

- **Status:** Concluída
- **Arquivos alterados:** `domain/{keepSavedResult,copyName,snapshot,simulate,entities}.ts` e testes
- **Evidência:** Red: módulos inexistentes. Green: `lint`, `typecheck`, `format:check` e `test` (1516) sem falhas.
- **Objetivo:** Corrigir textos ou copiar sem alterar nenhum número.
- **Referências:** RF-009-08, RN-009-04, RN-009-05, RN-009-28, CA-009-02; plan §4 e D61
- **Dependências:** T003
- **Arquivos:** `src/features/simulations/domain/{keepSavedResult,copyName,snapshot,entities}.ts` e testes
- **Conclusão:** Sem mudança, o retrato gerado é igual ao original, exceto textos, nomes de itens e marcas de ajuste.
- **Testes:** Unitários com versão de regras diferente da atual; decimais iguais escritos de outra forma; valor da hora e unidades por pedido não salvos; cada dado do cálculo alterado leva ao resultado novo e à versão atual; mudança desfeita volta ao salvo; margem no markup ignorada; nome da cópia com 142, 143 e 150 caracteres e com emoji no corte.
- **Commit:** `feat(simulations): mantém o resultado sem mudança no cálculo [T004]`

## T005 — Planeja a atualização de parâmetros

- **Status:** Concluída
- **Arquivos alterados:** `domain/{parameterUpdate,savedValues}.ts` e testes
- **Evidência:** Red: módulo inexistente. Green: `lint`, `typecheck`, `format:check` e `test` (1543) sem falhas. Duas rodadas anteriores falharam só por timeout e worker sem subir, com a máquina carregada.
- **Objetivo:** Saber o que mudou nos cadastros, o que falta escolher e qual é o efeito, sem tela.
- **Referências:** RF-009-05, RF-009-06, RN-009-18 a RN-009-21, CA-009-12, CA-009-13; plan §4
- **Dependências:** T004
- **Arquivos:** `src/features/simulations/domain/parameterUpdate.ts` e testes
- **Conclusão:** Aplicar o plano a uma simulação leva exatamente ao `after` calculado.
- **Testes:** Unitários de cada parâmetro alterado; nenhum alterado; ajustado; sem valor atual, sozinho e junto com outros; valor da hora sem tempo; margem no markup; só o nome alterado; cada item arquivado com e sem substituto; rolo trocado por outro e pelo custo padrão; canal substituto descarta taxas e margem ajustadas; item arquivado que já não está escolhido; formulário com pendência.
- **Commit:** `feat(simulations): planeja a atualização de parâmetros [T005]`

## T006 — Filtra e ordena a lista

- **Status:** Concluída
- **Arquivos alterados:** `SimulationListPage.tsx`, `simulationColumns.tsx`, `useSimulations.ts`, `list/{DateFilter,SimulationFilters}.tsx` e testes
- **Evidência:** Red: 10 falhas. Green: `lint`, `typecheck`, `format:check` e `test` (1554) sem falhas.
- **Objetivo:** Encontrar uma simulação por nome, período, situação, impressora, tipo e canal.
- **Referências:** RF-009-01, RF-009-02, RN-009-22 a RN-009-24, CA-009-07, RNF-009-01, RNF-009-03; plan §5 a §7
- **Dependências:** T002
- **Arquivos:** `src/features/simulations/presentation/{SimulationListPage,simulationColumns,useSimulations}.tsx`, `src/features/simulations/presentation/list/*` e testes
- **Conclusão:** Busca, filtros, ordem e página sobrevivem a recarregar e a voltar no navegador.
- **Testes:** Integração com MSW dos quatro estados; cada filtro e todos juntos no endereço; filtro muda e volta à página 1; valor inválido no endereço é ignorado; data incompleta; início depois do fim sem consulta; limpar filtros esvazia as datas; opção arquivada; falha das opções desativa só o filtro; margem não aplicável como `—`; cartões no celular.
- **Commit:** `feat(simulations): filtra e ordena a lista [T006]`

## T007 — Muda a situação e exclui

- **Status:** Concluída
- **Arquivos alterados:** `SimulationActions.tsx`, `useSimulations.ts`, `shared/ui/confirm-dialog.tsx` (devolve o foco a quem abriu) e testes
- **Evidência:** Red: 4 falhas e, depois, o foco perdido ao cancelar. Green: `lint`, `typecheck`, `format:check` e `test` (1561) sem falhas.
- **Objetivo:** Aprovar, voltar para Em análise e excluir pelo detalhe.
- **Referências:** RF-009-03, RF-009-07, RF-009-09, RN-009-16, CA-009-14, CA-009-21; plan §5 a §7
- **Dependências:** T002
- **Arquivos:** `src/features/simulations/presentation/{SimulationActions,SimulationDetailPage}.tsx`, `src/features/simulations/presentation/useSimulations.ts` e testes
- **Conclusão:** O detalhe continua a mostrar só o que foi salvo, sem consultar cadastro.
- **Testes:** Integração com MSW: as duas mudanças de situação; conflito e recarregar; já excluída; exclusão confirmada, cancelada e com falha; excluir leva à lista sem mostrar o registro; diálogo pelo teclado, com o nome da simulação.
- **Commit:** `feat(simulations): muda a situação e exclui pelo detalhe [T007]`

## T008 — Edita uma simulação

- **Status:** Concluída
- **Arquivos alterados:** `router.tsx`, `EditSimulationPage.tsx`, `SimulationActions.tsx`, `form/{toFormValues,useSimulationModel,useSaveSimulation,SimulationForm,PrintSection,ChannelSection,MaterialRow,ChannelComparison}`, `testing/simulations/sources.ts` e testes
- **Evidência:** Red: 19 falhas. Green: `lint`, `typecheck`, `format:check` e `test` (1584) sem falhas. O aviso da potência fica na seção Impressão, que está aberta: na seção Energia ele ficaria escondido.
- **Objetivo:** Abrir com os valores salvos, corrigir e salvar sem sobrescrever outra pessoa.
- **Referências:** RF-009-04, RN-009-02 a RN-009-14, RN-009-17, CA-009-02, CA-009-08 a CA-009-10, CA-009-13 a CA-009-15, RNF-009-01; plan §4 a §8
- **Dependências:** T004, T007
- **Arquivos:** `src/app/router.tsx`, `src/features/simulations/presentation/{EditSimulationPage,SimulationDetailPage}.tsx`, `src/features/simulations/presentation/form/*` e testes
- **Conclusão:**
  - "Editar" aparece no detalhe e funciona em qualquer situação.
  - Os testes da nova simulação passam sem mudar verificação.
- **Testes:** Unitário de `toFormValues` seguido de `readDraft` igual ao rascunho salvo. Integração com MSW: editar só o nome envia os mesmos números; peso com o kWh salvo; rolo trocado e de volta; tipo trocado com potência sugerida e ajustada; canal trocado, com aviso, e de volta; item arquivado marcado e salvo; aviso da potência; voltar ao sugerido; refetch não troca o que está aberto; conflito, excluída, item inexistente e falha de rede; saída sem salvar; situação mantida; inexistente e endereço inválido.
- **Commit:** `feat(simulations): edita uma simulação salva [T008]`

## T009 — Duplica uma simulação

- **Status:** Concluída
- **Arquivos alterados:** `NewSimulationPage.tsx`, `SimulationActions.tsx`, `form/SimulationForm.tsx`, `CopySimulation.test.tsx`
- **Evidência:** Red: 5 falhas, conferidas retirando a implementação. Green: `lint`, `typecheck`, `format:check` e `test` (1592) sem falhas.
- **Objetivo:** Partir de uma simulação salva sem alterá-la.
- **Referências:** RF-009-08, RN-009-04, RN-009-17, RN-009-28, CA-009-04; plan §4 e §7
- **Dependências:** T008
- **Arquivos:** `src/features/simulations/presentation/{NewSimulationPage,SimulationDetailPage}.tsx`, `src/features/simulations/presentation/form/*` e testes
- **Conclusão:** "Duplicar" aparece no detalhe, e nada é gravado até salvar.
- **Testes:** Integração com MSW: nome com " (cópia)", textos e valores da original; salvar sem mudança cria outra com os mesmos números; salvar nas duas situações; original inalterada; sair sem mexer não avisa, e com alteração avisa; original inexistente e identificador inválido; `/simulations/new` sem `from` como antes.
- **Commit:** `feat(simulations): duplica uma simulação [T009]`

## T010 — Atualiza os parâmetros no formulário

- **Status:** Concluída
- **Arquivos alterados:** `form/{ParameterNotice,ParameterUpdateDialog,ChangeTable,SubstituteFields,parameterText,applyUpdate,SimulationForm,schema,toFormValues}` e `ParameterUpdate.test.tsx`
- **Evidência:** Red: 11 falhas. Green: `lint`, `typecheck`, `format:check` e `test` (1605) sem falhas.
- **Objetivo:** Mostrar o que mudou nos cadastros e aplicar só com confirmação.
- **Referências:** RF-009-05, RF-009-06, RN-009-18 a RN-009-21, CA-009-03, CA-009-11 a CA-009-13, RNF-009-01; plan §4 e §7
- **Dependências:** T005, T009
- **Arquivos:** `src/features/simulations/presentation/form/{ParameterNotice,ParameterUpdateDialog,SimulationForm,useSimulationModel,schema}.tsx` e testes
- **Conclusão:** Funciona na edição e na cópia; na nova simulação, o aviso nunca aparece.
- **Testes:** Integração com MSW: sem diferença não há aviso; anterior, novo e efeito; cancelar não muda nem envia; confirmar e sair sem salvar avisa e não grava; confirmar e salvar grava os valores novos e permite navegar; ajustados mantidos; arquivado exige substituto; parâmetro sem valor atual; formulário com pendência; fontes mudam com o diálogo aberto; teclado, foco e lista no celular.
- **Commit:** `feat(simulations): atualiza os parâmetros com confirmação [T010]`

## T011 — Compara simulações

- **Status:** Concluída
- **Arquivos alterados:** `router.tsx`, `domain/compareSimulations.ts`, `presentation/{compare,list}/*`, `SimulationListPage.tsx`, `simulationColumns.tsx`, `simulationKeys.ts`, `useSimulations.ts` e testes
- **Evidência:** Red: 15 falhas. Green: `lint`, `typecheck`, `format:check` e `test` sem falhas.
- **Objetivo:** Escolher de 2 a 4 na lista e vê-las lado a lado.
- **Referências:** RF-009-10, RF-009-11, RN-009-25 a RN-009-27, CA-009-06, CA-009-20, RNF-009-01, RNF-009-02, RNF-009-04, RNF-009-05; plan §4, §6, §7 e D62
- **Dependências:** T006
- **Arquivos:** `src/app/router.tsx`, `src/features/simulations/domain/compareSimulations.ts`, `src/features/simulations/presentation/compare/*`, `src/features/simulations/presentation/list/*`, `src/features/simulations/presentation/{SimulationListPage,simulationColumns,simulationKeys,useSimulations}.tsx` e testes
- **Conclusão:** Nenhuma diferença ou destaque depende só de cor.
- **Testes:** Unitários de `compareSimulations`: cada linha, diferença positiva, negativa e zero, empate parcial, todas iguais, custos iguais só depois de arredondar, margem não aplicável. Integração: seleção entre páginas e filtros, ordem de escolha, limite de 4, uma só, limpar; comparação com 2, 3 e 4; recarregar; repetidos e inválidos no endereço; uma e todas inexistentes; carregando e erro; nome acessível da caixa e contagem anunciada.
- **Commit:** `feat(simulations): compara simulações lado a lado [T011]`

## T012 — Valida os fluxos no navegador

- **Status:** Concluída
- **Arquivos alterados:** `tests/e2e/simulations.spec.ts`
- **Evidência:** `test:e2e` → 46 passed, sem teste ignorado; `lint`, `typecheck`, `format:check` e `test` sem falhas. `fakeSupabase.ts` e o servidor falso não precisaram mudar.
- **Objetivo:** Provar os fluxos completos em navegador real.
- **Referências:** CA-009-03, CA-009-04, CA-009-06, CA-009-20, RNF-009-01, RNF-009-05; plan §9
- **Dependências:** T010, T011
- **Arquivos:** `tests/e2e/simulations.spec.ts`, `tests/e2e/fakeSupabase.ts`, `src/testing/simulations/fakeServer.ts`
- **Conclusão:** `test:e2e` sem falhas e sem teste ignorado.
- **Testes:** Editar, atualizar parâmetros, duplicar, comparar e excluir só pelo teclado; período digitado, incompleto e limpo; os mesmos fluxos em 360 px sem rolagem lateral da página; falta de rede ao salvar mantém o digitado.
- **Commit:** `test(simulations): valida histórico e comparação no navegador [T012]`

## T013 — Valida na imagem e documenta

- **Status:** Concluída
- **Arquivos alterados:** `tests/docker/simulations.test.ts`, `README.md`, `constitution.md`, `architecture.md` (P20), `index.md` (`in_validation`)
- **Evidência:** `test:docker` 68 passed, `test:e2e` 46 passed, `test` 1628 passed, `test:db` 435 PASS, `db:lint` sem erro, `build`, `lint`, `typecheck` e `format:check` sem falhas.
- **Correção após a entrega (24/12/2026):** `CA-009-19` falhou em 2 de 4 execuções na validação, porque `save` também casava o anúncio para leitor de tela. Com `{ exact: true }`: arquivo de simulações 14/14 em 6 execuções seguidas, `test:docker` 68 passed, `lint`, `typecheck` e `format:check` sem falhas.
- **Estabilização de `npm run test` (24/12/2026):** devolvida pelo arquivamento. Causa: esperas curtas (1 s em `findBy`/`waitFor`, 5 s por teste e por `open()`) com 7 workers jsdom em 8 GB de RAM, já em swap. A 009 não deixou os testes anteriores mais pesados (178 testes comuns de simulações: 16,9 s antes, 18,3 s depois, um worker); acrescentou 195 testes. Mudança: `maxWorkers: '50%'` e `testTimeout: 30_000` no `vite.config.ts`, `asyncUtilTimeout: 10_000` no `tests/setup.ts` e remoção dos 31 limites locais de 2, 3 e 5 s; nenhuma verificação mudou. Antes: 7 falhas na terceira de 3 execuções. Depois: 1628/1628 em 5 execuções seguidas (66 a 74 s) e em 1 com 8 processos extras ocupando a CPU (carga até 54; 117 s). Uma tentativa intermediária (5 s e 20 s) ainda falhou 3 testes em 1 de 5.
- **Objetivo:** Provar os valores no banco real e registrar o uso.
- **Referências:** CA-009-01, CA-009-02, CA-009-08, CA-009-15, CA-009-18, CA-009-19, RN-009-01; plan §9 e §11
- **Dependências:** T012
- **Arquivos:** `tests/docker/simulations.test.ts`, `README.md`, `docs/sdd/constitution.md`, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`
- **Conclusão:**
  - `build`, `test:e2e` e `test:docker` sem falhas.
  - O README explica a área e avisa que a imagem nova exige `db migrate`.
  - A constituição passa a citar só regras permanentes novas, se houver.
  - Status da 009 alterado para `in_validation` no índice.
- **Testes:** Com Supabase local: mudar rolo, kWh e taxas mantém o retrato; editar só o nome mantém cada número e a versão das regras; mudar o peso usa o kWh salvo; dois materiais do mesmo tipo aparecem e contam uma vez; simulação de 23h30 no dia certo; edição concorrente; exclusão; CSP sem violação.
- **Commit:** `test(simulations): valida o histórico na imagem e documenta a área [T013]`

## Cobertura

| Requisitos | Tarefas |
| --- | --- |
| RF-009-01, RF-009-02 | T002, T006 |
| RF-009-03, RF-009-07, RF-009-09 | T001, T002, T007 |
| RF-009-04 | T001, T003, T008 |
| RF-009-05, RF-009-06 | T005, T010 |
| RF-009-08 | T004, T009 |
| RF-009-10, RF-009-11 | T011 |
| RN-009-01 a RN-009-12 | T001, T003, T004, T008, T013 |
| RN-009-13 a RN-009-16 | T001, T002, T007, T008 |
| RN-009-17 a RN-009-21 | T003, T005, T008 a T010 |
| RN-009-22 a RN-009-24 | T002, T006 |
| RN-009-25 a RN-009-28 | T004, T009, T011 |
| RNF-009-01 a RNF-009-05 | T002, T006, T008, T010 a T012 |
| CA-009-01, CA-009-02, CA-009-08 | T003, T004, T008, T013 |
| CA-009-03, CA-009-11 a CA-009-13 | T003, T005, T008, T010, T012 |
| CA-009-04, CA-009-06, CA-009-20 | T009, T011, T012 |
| CA-009-05 | Transferido para a 010 |
| CA-009-07, CA-009-18, CA-009-19 | T002, T006, T013 |
| CA-009-09, CA-009-10 | T003, T008 |
| CA-009-14 a CA-009-17, CA-009-21 | T001, T007, T008, T013 |
