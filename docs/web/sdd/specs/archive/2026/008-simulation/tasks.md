# Tarefas — 008

**Status final:** `completed` · **Concluída e arquivada em:** 24/12/2026, depois da reexecução das validações pelo `spec-react-archive`.

**Validação do arquivamento (24/12/2026):** `format:check`, `lint`, `typecheck` e `build` sem falhas; `test` 1429/1429; `test:e2e` 42/42; `test:docker` 62/62. Depois de `supabase db reset` no local: `db:lint` sem erros, `test:db` 404/404 e tipos gerados iguais aos versionados. Nenhum teste desabilitado.

**Aprovação humana (24/12/2026):** o usuário aprovou os cinco detalhes da spec §11.

**Ressalvas**

- A migration desta spec não foi aplicada nem conferida no projeto hospedado, como as das specs 003 a 006.
- `test:db` exige banco recém-criado: antes do reset, falharam uma verificação de `09_app_settings` e uma de `10_sales_channels`, que esperam a versão inicial dos registros.
- A volta da outra aba (CA-008-11) é provada com o evento `visibilitychange` simulado.

Um commit por tarefa, na branch `feat/008-simulation`, criada a partir do estado em que a 007 foi arquivada. Status possíveis: Pendente, Em andamento, Bloqueada e Concluída. Registre em cada tarefa os arquivos alterados, os comandos executados e os resultados.

Toda tarefa termina com `lint`, `typecheck`, `format:check` e `test` sem falhas. Tarefa com migration também exige `db:reset`, `db:lint`, `test:db` e `db:types`.

## T001 — Consulta os cadastros para escolha

- **Status:** Concluída
- **Objetivo:** Ter impressoras, custos de material, rolos e canais ativos em uma consulta por cadastro.
- **Referências:** spec §4, RN-008-09 a RN-008-11; plan §4, §5 e §9
- **Dependências:** nenhuma
- **Arquivos:** `src/features/{printers,materials,channels}/{domain,data,presentation}/*`, `src/testing/{printers,materials,settings}/*` e testes, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`
- **Conclusão:**
  - Nenhuma verificação existente dessas áreas é alterada.
  - D53 a D58 e P17 registradas.
  - Status da 008 alterado para `in_progress` no índice.
- **Testes:** Repositórios com MSW: arquivados de fora, ordem, decimal exato, potências por tipo, lista vazia e falha.
- **Commit:** `feat(core): consulta cadastros ativos para simulação [T001]`
- **Evidência:** `listActive`/`listWithCosts` nas features de impressoras, materiais (tipos e rolos) e canais, com chaves `active`; três `listActive.test.ts` novos (red: 9 falhas; green). D53–D58 e P17 registradas; 008 `in_progress`. `lint`, `typecheck`, `format:check` e `test` (1242) sem falhas; nenhuma verificação existente alterada.

## T002 — Cria as simulações no banco

- **Status:** Concluída
- **Objetivo:** Retrato íntegro, gravado de uma vez e protegido pelo banco.
- **Referências:** RF-008-18, RN-008-05, RN-008-07, RN-008-18, RN-008-19, CA-008-14 a CA-008-16, spec §3; plan §2 e P17
- **Dependências:** nenhuma
- **Arquivos:** `supabase/migrations/<timestamp>_create_simulations.sql`, `supabase/tests/11_simulations.test.sql`, `src/infrastructure/supabase/database.types.ts`, `docs/sdd/project/architecture.md`
- **Conclusão:**
  - A função grava simulação e materiais ou nada.
  - Depois de salva, só `status` muda, e só para aprovada.
  - P17 resolvida ou trocada pela alternativa do plano.
- **Testes:** pgTAP de cada constraint e seus limites; soma dos componentes e custo unitário divergentes; função com sucesso, sem materiais e com material inválido no fim; autoria e versão pelo trigger; decimal longo mantido; `select`, `insert`, aprovação e função permitidos a usuário ativo e negados a `anon` e a conta desativada; mudar custo, voltar para Em análise e excluir recusados; material em simulação antiga recusado; exclusão recusada de impressora, tipo, rolo e canal em uso, com arquivamento aceito; `02_security_guard` passando.
- **Commit:** `feat(database): cria as simulações [T002]`
- **Evidência:** Migration `20261224180000_create_simulations.sql` (2 tabelas, RLS, `create_simulation`), `11_simulations.test.sql` (98 asserções, escrito antes da migration; a execução anterior a ela falhou por erro de sintaxe do próprio teste, então não vale como red), `database.types.ts` regenerado. `db:reset`, `db:lint` (sem erros), `test:db` (404) e `db:types`; `lint`, `typecheck`, `format:check`, `test` sem falhas (um teste de `PrinterDetailPage` falhou uma vez sob carga e passou nas repetições). P17 resolvida (pgTAP e `supabase-js` contra o local). Somado ao plano: índice em `created_by`. Nada foi enviado ao projeto remoto.

## T003 — Calcula a simulação

- **Status:** Concluída
- **Objetivo:** Do rascunho e dos cadastros ao resultado ou à lista do que falta, sem tela.
- **Referências:** RF-008-02 a RF-008-08, RF-008-15, RN-008-01, RN-008-09 a RN-008-13, RN-008-16, RN-008-20, CA-008-01, CA-008-05, CA-008-06, CA-008-13, CA-008-17, CA-008-18, RNF-008-02; plan §3
- **Dependências:** T001
- **Arquivos:** `src/features/simulations/domain/{entities,simulate}.ts` e testes
- **Conclusão:** Nenhuma fórmula do motor é refeita, e nenhum arquivo importa React, Supabase ou código de tela.
- **Testes:** Unitários do exemplo da 007; rolo inteiro de 750 g; potência por tipo, em empate, sem peso e ajustada; manutenção da impressora, geral e zero; cada cadastro ausente ou indisponível; ajuste vazio não vira zero nem sugestão; valor da hora com e sem tempo; canal não configurado; erro só no canal mantém o custo; uma pendência por causa, sem repetição.
- **Commit:** `feat(simulations): calcula a simulação a partir dos cadastros [T003]`
- **Evidência:** `features/simulations/domain/{entities,simulate}.ts` e `simulate.test.ts` (red antes da implementação), fixtures em `src/testing/simulations/fixtures.ts`. Desvio: `materialRowCost` exportado de `pricing/domain/batchCost.ts` para o custo por linha não refazer fórmula fora do motor (D50). `lint`, `typecheck`, `format:check`, `test` sem falhas.

## T004 — Compara canais e monta o retrato

- **Status:** Concluída
- **Objetivo:** Preço em cada canal para a mesma impressão e o registro completo do que foi calculado.
- **Referências:** RF-008-16, RN-008-02, RN-008-03, RN-008-05, RN-008-14, RN-008-15, CA-008-04, CA-008-10; plan §3
- **Dependências:** T003
- **Arquivos:** `src/features/simulations/domain/{compareChannels,snapshot,SimulationRepository}.ts`, `src/features/pricing/domain/rulesVersion.ts` e testes
- **Conclusão:** A linha de um canal não selecionado é igual ao resultado de escolhê-lo.
- **Testes:** Unitários com embalagem sugerida e ajustada, markup e margem, taxas ajustadas só no selecionado, taxa por pedido com unidades, selecionado não configurado completo e incompleto, contagem dos não configurados; retrato com cada campo, ajustados, só o percentual do modo usado, unidades só na taxa por pedido, e `null` com pendência.
- **Commit:** `feat(simulations): compara canais e monta o retrato [T004]`
- **Evidência:** `compareChannels.ts`, `snapshot.ts`, `SimulationRepository.ts`, `pricing/domain/rulesVersion.ts` e testes. Os testes foram escritos junto, mas o red não foi executado antes da implementação. `withChannel` concentra o descarte da RN-008-08, para a tela reutilizar. `lint`, `typecheck`, `format:check`, `test` sem falhas.

## T005 — Acessa as simulações no Supabase

- **Status:** Concluída
- **Objetivo:** Repositório que grava, lista, lê e aprova.
- **Referências:** RF-008-18, RF-008-21, RF-008-22, RN-008-05, RN-008-07, RNF-008-02; plan §4
- **Dependências:** T002, T004
- **Arquivos:** `src/features/simulations/data/*.ts`, `src/testing/simulations/*` e testes
- **Conclusão:** Nenhuma linha crua sai de `data/`; o retrato lido é igual ao gravado.
- **Testes:** Mappers de ida e volta com decimal além da precisão de `number`; repositório com MSW: ordem, página além do fim, detalhe, inexistente, item excluído, aprovar e versão antiga.
- **Commit:** `feat(simulations): acessa as simulações no Supabase [T005]`
- **Evidência:** `features/simulations/data/*`, `src/testing/simulations/{fakeServer,msw}.ts` e testes (red executado antes da implementação). `componentShare` exportado do motor, para a participação lida do banco não repetir a fórmula. `lint`, `typecheck`, `format:check`, `test` (1321) sem falhas.

## T006 — Mostra a lista e o detalhe

- **Status:** Concluída
- **Objetivo:** Reencontrar, consultar e aprovar uma simulação salva.
- **Referências:** RF-008-09 a RF-008-12, RF-008-19 a RF-008-22, RN-008-19, CA-008-07, CA-008-08, RNF-008-05; plan §5 a §7
- **Dependências:** T005
- **Arquivos:** `src/features/simulations/presentation/{simulationKeys,useSimulations}.ts`, `src/features/simulations/presentation/result/*`, `SimulationListPage.tsx`, `SimulationDetailPage.tsx`, `SimulationActions.tsx`, `src/app/router.tsx`, `src/app/routes.test.tsx` e testes
- **Conclusão:**
  - O detalhe só usa dados da simulação.
  - "Nova simulação" entra na T008, com a rota dela.
- **Testes:** Integração dos quatro estados da lista e do detalhe, paginação, identificador inválido, marca "Ajustado", tabela e gráfico somando o total, custo zero, aprovar, conflito e aprovada sem o botão.
- **Commit:** `feat(simulations): mostra a lista e o detalhe [T006]`
- **Evidência:** Lista e detalhe (`presentation/*`, `result/*`), rotas `/simulations` e `/simulations/:id`; testes de integração (red: 17 falhas). `/simulations` saiu dos casos em construção. `perPiece`/`perBatch` exportados do motor (D50). `lint`, `typecheck`, `format:check`, `test` (1337) e `build` sem falhas.

## T007 — Lê e explica o formulário

- **Status:** Concluída
- **Objetivo:** Validar cada campo ao digitar e dizer o que corrigir e onde.
- **Referências:** RF-008-05, RF-008-07, RF-008-15, RN-008-17, CA-008-17, spec §4 e §7; plan §6
- **Dependências:** T003
- **Arquivos:** `src/features/simulations/presentation/form/{schema,readDraft,issueText}.ts`, `AdjustableField.tsx` e testes
- **Conclusão:** Toda pendência possível do domínio tem texto, campo e, quando o caso, atalho.
- **Testes:** Unitários dos limites da spec §4, texto inválido prevalecendo sobre "não informado" e textos da §7; `AdjustableField`: exibe a sugestão, acompanha a mudança dela, ajusta, apaga, volta ao sugerido, focar e sair sem digitar não vira ajuste, valor sem sugestão.
- **Commit:** `feat(simulations): valida e explica o formulário [T007]`
- **Evidência:** `presentation/form/{schema,readDraft,issueText}.ts`, `AdjustableField.tsx` e testes (red executado antes da implementação). O schema Zod valida só textos e nome; os limites numéricos ficam em `FIELDS`, usados a cada tecla, para que salvar com pendência leve à lista de correções. `lint`, `typecheck`, `format:check`, `test` sem falhas.

## T008 — Calcula enquanto a pessoa preenche

- **Status:** Concluída
- **Objetivo:** Tela de nova simulação com resultado ou pendências sempre atuais.
- **Referências:** RF-008-01 a RF-008-13, RF-008-15, RF-008-20, RN-008-06, RN-008-08, RN-008-13, RN-008-16, CA-008-01 a CA-008-03, CA-008-05, CA-008-06, CA-008-11, CA-008-13, RNF-008-01, RNF-008-03, RNF-008-04; plan §5 e §6
- **Dependências:** T006, T007
- **Arquivos:** `src/features/simulations/presentation/useSimulationSources.ts`, `NewSimulationPage.tsx`, `form/*`, `src/app/router.tsx`, lista e detalhe (botão "Nova simulação") e testes
- **Conclusão:** Sem botão de calcular, e nenhum resultado antigo aparece com dado inválido.
- **Testes:** Integração de carregando, erro e nova tentativa; padrões iniciais e ausência deles; exemplo da 007; segundo material e remoção; origem da manutenção; ajuste preservado ao trocar material e impressora; canal trocado com e sem ajustes; pendência com atalho e releitura ao voltar o foco; item da lista abre a seção e recebe o foco; item arquivado durante o preenchimento; aviso ao sair.
- **Commit:** `feat(simulations): calcula durante o preenchimento [T008]`
- **Evidência:** `useSimulationSources.ts`, `NewSimulationPage.tsx`, `presentation/form/*` (seções, painel de resultado, resumo do celular, anúncio), rota `/simulations/new`, botão "Nova simulação" na lista e no detalhe e `scroll-padding` em `index.css`. 24 testes de integração (red: 23 falhas). `lint`, `typecheck`, `format:check`, `test` (1408) e `build` sem falhas.

## T009 — Compara canais e testa preços

- **Status:** Concluída
- **Objetivo:** Decidir onde e por quanto vender sem redigitar.
- **Referências:** RF-008-14, RF-008-16, RF-008-17, RN-008-02 a RN-008-04, RN-008-08, RN-008-14, RN-008-15, CA-008-04, CA-008-10; plan §6
- **Dependências:** T008
- **Arquivos:** `src/features/simulations/presentation/form/{ChannelComparison,PriceTest}.tsx` e testes
- **Conclusão:** Testar um preço não altera o sugerido nem marca o formulário como alterado.
- **Testes:** Integração de preço com lucro, sem lucro, com prejuízo, vazio e inválido; comparação com selecionado, arquivado de fora, aviso dos não configurados, erro só no selecionado e "Usar canal" com preço igual ao da linha.
- **Commit:** `feat(simulations): compara canais e testa preços [T009]`
- **Evidência:** `form/{ChannelComparison,PriceTest}.tsx` e `ComparisonAndPrice.test.tsx` (red: 11 falhas). O preço testado é estado da tela, fora do `<form>` (verificado por teste), então não marca o formulário como alterado. A comparação aparece mesmo com o custo do canal escolhido pendente (RN-008-16). `lint`, `typecheck`, `format:check`, `test` e `build` sem falhas.

## T010 — Salva a simulação

- **Status:** Concluída
- **Objetivo:** Gravar exatamente o que a tela mostra, em uma das duas situações.
- **Referências:** RF-008-18, RF-008-19, RN-008-04 a RN-008-07, RN-008-17, CA-008-07; plan §4 a §7
- **Dependências:** T008
- **Arquivos:** `src/features/simulations/presentation/{NewSimulationPage.tsx,useSimulations.ts,form/*}` e testes
- **Conclusão:** Uma falha mantém tudo preenchido e não mostra sucesso.
- **Testes:** Integração das duas situações, sem nome, com pendência (nada enviado e foco na lista), prejuízo testado sem impedir, envio duplo, consulta que chega durante o envio sem alterar o enviado, item excluído, falta de rede e detalhe depois de salvar.
- **Commit:** `feat(simulations): salva a simulação [T010]`
- **Evidência:** `form/useSaveSimulation.ts`, botões no fim do resultado, mensagem de falha no topo e `Save.test.tsx` (red: 9 falhas). O clique fixa o cálculo exibido; com pendência nada é enviado e o foco vai à lista. `lint`, `typecheck`, `format:check`, `test` e `build` sem falhas.

## T011 — Valida o fluxo no navegador

- **Status:** Concluída
- **Objetivo:** Provar o uso real por teclado, em celular e entre abas.
- **Referências:** CA-008-01, CA-008-07, CA-008-09, CA-008-11, RNF-008-01; plan §6 e §8
- **Dependências:** T009, T010
- **Arquivos:** `tests/e2e/simulations.spec.ts`, `tests/e2e/fakeSupabase.ts`, ajustes de layout em `src/features/simulations/presentation/`
- **Conclusão:** Os testes existentes do Playwright continuam passando sem perder critério.
- **Testes:** Exemplo da 007 só por teclado até o detalhe e após atualizar; tarifa configurada em outra aba; fluxo completo em 360 px, sem rolagem lateral e sem o resumo cobrir o campo em foco; falta de rede ao salvar.
- **Commit:** `test(simulations): valida o fluxo no navegador [T011]`
- **Evidência:** `tests/e2e/simulations.spec.ts` (6 cenários) e `fakeSupabase.ts`. A captura de tela mostrou a comparação cortada a 1280 px (325 px escondidos) e a tabela de componentes cortada a 360 px (66 px); os dois foram reproduzidos por teste antes da correção. A comparação no desktop passou a ter os canais nas colunas e a tabela de componentes ganhou fonte e espaçamento menores no celular. `lint`, `typecheck`, `format:check`, `test` (1428), `build` e `test:e2e` (42) sem falhas. A volta de outra aba é simulada com `visibilitychange`, porque o Chromium sem janela não a emite.

## T012 — Valida a imagem e documenta

- **Status:** Concluída
- **Objetivo:** Provar a spec com banco e imagem reais.
- **Referências:** CA-008-07, CA-008-12, CA-008-14, RN-008-19, RNF-008-02; plan §8 e §10
- **Dependências:** T011
- **Arquivos:** `tests/docker/simulations.test.ts`, `README.md`, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`
- **Conclusão:**
  - README explica a área e a necessidade de `db migrate`.
  - Status da 008 alterado para `in_validation` no índice.
  - O teste devolve o banco local ao estado original.
- **Testes:** Docker: valores exatos no banco e após atualizar; tarifa, rolo, impressora e canal alterados sem mudar a simulação; exclusão recusada na tela para os quatro cadastros; dois usuários aprovando a mesma simulação; nenhuma violação de CSP. `build`, `test:e2e`, `test:db` e `test:docker` completos.
- **Commit:** `test(simulations): valida a imagem e documenta a área [T012]`
- **Evidência:** `tests/docker/simulations.test.ts` (8 cenários), README, `architecture.md` e índice em `in_validation`. A mensagem de tipo de material em uso passou a citar simulações (RN-008-19), e o 360 px do detalhe passou a conferir as duas tabelas. Após `db:reset`: `lint`, `typecheck`, `format:check`, `build`, `test:e2e` (42), `db:lint`, `test:db` (404), `db:types` (sem diferença) e `test:docker` (62) sem falhas. `test`: a primeira execução teve 1 falha em `PrinterListPage.test.tsx` (RF-004-01, tabela não encontrada no prazo, com a máquina carregada); o arquivo passou 3 vezes isolado e a suíte completa passou 2 vezes (1428). O banco local ficou sem simulações e sem os cadastros semeados.

Depois da T012, `form/Responsiveness.test.tsx` passou a verificar RNF-008-03 e RNF-008-04, que não tinham teste (escrito depois da implementação, sem etapa red). `lint`, `typecheck`, `format:check` e `test` (1429) sem falhas.

## Cobertura

| Requisito | Tarefas |
| --- | --- |
| RF-008-01 a RF-008-08 | T003, T007, T008 |
| RF-008-09 a RF-008-13, RF-008-15, RF-008-20 | T003, T006, T007, T008 |
| RF-008-14, RF-008-16, RF-008-17 | T004, T009 |
| RF-008-18, RF-008-19 | T002, T005, T006, T010 |
| RF-008-21, RF-008-22 | T005, T006 |
| RN-008-01, RN-008-09 a RN-008-13, RN-008-16, RN-008-20 | T003, T008 |
| RN-008-02 a RN-008-04, RN-008-14, RN-008-15 | T004, T009 |
| RN-008-05 a RN-008-08, RN-008-17 | T002, T004, T005, T007, T008, T010 |
| RN-008-18, RN-008-19 | T002, T006, T012 |
| CA-008-01 a CA-008-06 | T003, T004, T008, T009, T011 |
| CA-008-07 a CA-008-11 | T004, T006, T008 a T012 |
| CA-008-12 a CA-008-18 | T002, T003, T007, T008, T012 |
| RNF-008-01 a RNF-008-05 | T003, T005, T006, T008, T011, T012 |
