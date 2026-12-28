# Tarefas — 013

**Status final:** `completed` · **Concluída e arquivada em:** 25/12/2026, depois da reexecução das validações pelo `spec-react-archive`.

**Validação do arquivamento (25/12/2026, sobre `e21c327`):** `format:check`, `lint`, `typecheck` e `build` sem falhas; `test` 2382/2382; `test:e2e` 86/86; no Supabase local, com as 16 migrations aplicadas, `db:lint` sem erros, `test:db` 806/806 e tipos gerados iguais aos versionados; `test:docker` 102/102. O `db:reset` não foi repetido no arquivamento; a aplicação das migrations do projeto em banco descartável foi exercitada por `dbMigrate.test.ts`. Nenhum teste desabilitado.

**Confirmado pelo usuário (25/12/2026):** conferência dos arquivos no Excel em português pelo roteiro da T009, sem problemas (P30, CA-013-06 e CA-013-08), e os cinco detalhes da spec §11.

**Ressalvas:** nada foi conferido em projeto Supabase hospedado; a instalação existente precisa de `db migrate`. Teclado, 360 px e nomes acessíveis têm teste, mas não houve auditoria completa de WCAG AA, como a de contraste. O texto "Nenhum item com preço sugerido no período." (T007) não consta na spec §6.

Requisitos em [`spec.md`](spec.md) e projeto em [`plan.md`](plan.md).

**Pré-requisito:** 012 validada. Um commit por tarefa, na branch `feat/013-reports`. Status possíveis: Pendente, Em andamento, Bloqueada e Concluída. Registre em cada tarefa os arquivos alterados, os comandos executados e os resultados.

Toda tarefa termina com `lint`, `typecheck`, `format:check` e `test` sem falhas. A T002 também exige `db:reset`, `db:lint`, `test:db` e `db:types`.

`/reports` continua "Em construção" até a T007, que publica as quatro abas de uma vez.

## T001 — Corrige filtros escolhidos em sequência

- **Status:** Concluída
- **Objetivo:** Nenhum filtro apagar o anterior, em todas as listagens.
- **Referências:** RF-013-13, CA-013-15; plan §7, P27
- **Dependências:** nenhuma
- **Arquivos:** `src/shared/lib/useListParams.ts` e teste, `tests/e2e/sales.spec.ts`, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`
- **Conclusão:**
  - O teste novo falha antes da correção e passa depois.
  - `setFilters` muda vários filtros em uma só entrada do histórico.
  - P27 marcada como resolvida; status da 013 alterado para `in_progress` no índice.
- **Testes:** Unitários: dois e três filtros no mesmo instante; filtro seguido de ordenação, página e limpeza; voltar e avançar; link externo que muda o endereço. E2E: dois filtros de vendas sem espera, com 8 repetições. Suíte inteira e `test:e2e` sem falhas.
- **Commit:** `fix(ui): mantém filtros escolhidos em sequência [T001]`
- **Evidência:** `useListParams` parte do último pedido até o endereço mudar e ganhou `setFilters`. Arquivos: `useListParams.ts` e teste, `sales.spec.ts`, `architecture.md`, `index.md`. Vermelho: 4 de 7 unitários e 5 de 8 repetições E2E falhavam sem a correção. Verde: `lint`, `typecheck`, `format:check` sem falhas; `vitest run` 2194/2194; `playwright test` 78/78.

## T002 — Cria as funções dos relatórios

- **Status:** Concluída
- **Objetivo:** Somar um só recorte no banco, com filtros iguais em todos os relatórios.
- **Referências:** RF-013-02, RN-013-01, RN-013-03 a RN-013-07, RN-013-10, RN-013-11, RN-013-13, CA-013-03 a CA-013-05, CA-013-09, CA-013-12, CA-013-14, RNF-013-02, RNF-013-03; plan §3, D78 a D82, P28
- **Dependências:** nenhuma
- **Arquivos:** `supabase/migrations/<timestamp>_create_report_functions.sql`, `supabase/tests/17_reports.test.sql`, `src/infrastructure/supabase/database.types.ts`, `docs/sdd/project/architecture.md`
- **Conclusão:**
  - P28 verificada com `supabase-js` no banco local; se falhar, a alternativa do plano é adotada antes do commit.
  - D78 a D82 e P28 a P30 registradas.
- **Testes:** pgTAP: três situações; início e fim inclusivos; cada filtro, "sem categoria" e todos juntos; venda com vários itens e produto em duas linhas; renomeado, inativo e arquivado; somas de produtos, canais, evolução e itens iguais ao resumo; recebido e sugerido zero; semana iniciada na segunda e agrupamento inválido; itens sem sugerido; mudança no cadastro sem efeito; `anon` recusado e conta desativada sem dados em cada função; `02_security_guard` passando.
- **Commit:** `feat(database): cria as funções dos relatórios [T002]`
- **Evidência:** Migration `*_create_report_functions.sql` com o recorte e 7 funções; `17_reports.test.sql`; tipos regenerados; D78 a D82 e P28 a P30 registradas. Vermelho: `report_summary does not exist`. Verde: `db reset` (local), `test db` 806/806 em 17 arquivos, `db lint` sem erros, `db:types`; `lint`, `typecheck`, `format:check` e `vitest run` sem falhas. P28 verificada com `supabase-js`: a coluna de ordenação precisa estar no `select`.

## T003 — Define período, evolução e comparação

- **Status:** Concluída
- **Objetivo:** Ter as regras dos relatórios em funções puras.
- **Referências:** RF-013-01, RF-013-04, RN-013-02, RN-013-06, RN-013-07, RN-013-12, RN-013-13, CA-013-01, CA-013-02, CA-013-10, CA-013-11, spec §7; plan §4
- **Dependências:** nenhuma
- **Arquivos:** `src/features/reports/domain/{entities,ReportRepository,period,timeline,indicators}.ts` e testes
- **Conclusão:** O `domain/` não importa React, Supabase nem código de tela.
- **Testes:** Unitários: cada opção de período em 1º de janeiro, 1º de março de ano bissexto e no exemplo da spec; 23h30 de São Paulo com o computador em outro fuso; período incompleto, invertido, de 10 anos e com um dia a mais; limites de 31, 32, 180, 181, 366 e 367 dias; agrupamento escolhido que deixa de caber; semanas e meses cortados e zerados; ordenação; escala com lucro negativo e tudo zero; CA-013-01 e CA-013-10; sugerido zero.
- **Commit:** `feat(reports): define período, evolução e comparação [T003]`
- **Evidência:** `features/reports/domain` (período, evolução, indicadores, entidades e interface do repositório) com testes. Vermelho: os 3 arquivos de teste falhavam por módulo ausente. Verde: 54 testes do domínio; `lint`, `typecheck`, `format:check` e `vitest run` sem falhas. Ajuste ao plano: `chartBars` devolve `{ zero, bars }`, porque a tela precisa da posição da linha de zero.

## T004 — Prepara as peças compartilhadas

- **Status:** Concluída
- **Objetivo:** Ter CSV, download, leitura completa e linha de total prontos para as telas.
- **Referências:** RF-013-05, RF-013-09, RF-013-12, RN-013-09, RN-013-16, CA-013-07, CA-013-08, RNF-013-02; plan §2, §5 e §7, D80, D81
- **Dependências:** nenhuma
- **Arquivos:** `src/shared/lib/{csv,download}.ts`, `src/infrastructure/supabase/page.ts`, `src/core/errors/*` (erro de dados alterados), `src/shared/ui/{data-table,block,indicator-card}.tsx`, `src/features/dashboard/presentation/*` (importações) e testes
- **Conclusão:**
  - `Block` e `IndicatorCard` conferidos com o que a 012 entregou e movidos sem mudar comportamento.
  - Tabelas sem `totals` ficam iguais.
- **Testes:** Unitários do CSV: BOM, CRLF, acento, `;`, aspas, quebra de linha, cada sinal de fórmula e sua forma larga, `00123`, negativo legítimo, vazio e decimal além do `number`; `fetchAll` com 2.500 linhas, servidor que limita a menos de 1.000, total alterado, bloco vazio, chave repetida e interrupção; `DataTable` com total na tabela e no cartão. Testes do dashboard sem alteração de resultado.
- **Commit:** `feat(ui): prepara CSV, leitura completa e totais de tabela [T004]`
- **Evidência:** CSV, download, `fetchAll`, erro `DATA_CHANGED`, `totals` no `DataTable`; `Block` e `IndicatorCard` movidos para `shared/ui` sem mudança de conteúdo. Vermelho: módulos ausentes e 11 testes falhando. Verde: `lint`, `typecheck`, `format:check` e `vitest run` 2283/2283, com os testes do dashboard inalterados.

## T005 — Acessa os relatórios no Supabase

- **Status:** Concluída
- **Objetivo:** Repositório tipado e consultas por bloco.
- **Referências:** RF-013-02, RF-013-05, RF-013-11, RN-013-15, RNF-013-02, RNF-013-03; plan §5 e §6
- **Dependências:** T002, T003, T004
- **Arquivos:** `src/features/reports/data/*`, `src/features/reports/presentation/{reportKeys,useReports}.ts`, `src/testing/reports/*` e testes
- **Conclusão:** Nenhum DTO sai de `data/`. Só ordenações conhecidas chegam ao banco.
- **Testes:** Mapper com decimais exatos; com MSW, cada função com sucesso e falha, filtros ausentes e juntos, "sem categoria", ordenação com desempate e nulos por último, página além do fim, leitura completa e período inválido sem consulta.
- **Commit:** `feat(reports): acessa os relatórios [T005]`
- **Evidência:** `features/reports/data`, `reportKeys`, `useReports` e `src/testing/reports` com testes. `REPORT_SORTS` fica em `domain/ReportRepository.ts`. Verde: `lint`, `typecheck`, `format:check` e `vitest run` 2307/2307.

## T006 — Mostra filtros, resumo e evolução

- **Status:** Concluída
- **Objetivo:** Ler o resultado do período e como ele evoluiu.
- **Referências:** RF-013-01 a RF-013-05, RF-013-07, RN-013-02, RN-013-05, RN-013-08, RN-013-12, RN-013-13, CA-013-11, CA-013-16, RNF-013-01, RNF-013-04, spec §6 e §7; plan §7
- **Dependências:** T001, T005
- **Arquivos:** `src/features/reports/presentation/{useReportParams.ts,ReportLayout,ReportFilters,PeriodFilter,OverviewPage,Summary,Timeline,TimelineChart}.tsx` e testes
- **Conclusão:** Período, filtros ativos e o aviso gerencial ficam visíveis em todos os estados.
- **Testes:** Com MSW: mês atual como padrão; cada opção; personalizado iniciando com o intervalo em uso; os três erros de período; filtros juntos e `id` inexistente; falha de um filtro; carregando, vazio, erro e nova tentativa por bloco; agrupamento automático e escolhido; prejuízo no gráfico; tabela com total, ordenação e página.
- **Commit:** `feat(reports): mostra resumo e evolução [T006]`
- **Evidência:** `useReportParams`, `ReportLayout`, filtros, período, resumo, evolução, gráfico em SVG próprio e `NoSales` (peça extra, compartilhada pelas abas), com testes em `OverviewPage.test.tsx`. A consulta da evolução devolve os pontos com o intervalo deles, para o dado anterior não se misturar ao novo. Verde: `lint`, `typecheck`, `format:check` e `vitest run` 2330/2330. A rota é publicada na T007.

## T007 — Mostra produtos, canais e preços

- **Status:** Concluída
- **Objetivo:** Saber o que vende, onde e a que preço, e publicar a área.
- **Referências:** RF-013-03, RF-013-05, RF-013-06, RN-013-04, RN-013-06 a RN-013-08, RN-013-10, RN-013-14, RN-013-15, CA-013-05, CA-013-09, CA-013-10, CA-013-16, spec §6; plan §7
- **Dependências:** T006
- **Arquivos:** `src/features/reports/presentation/{ProductReportPage,ChannelReportPage,PriceReportPage,reportColumns}.tsx`, `src/features/reports/presentation/salesLink.ts`, `src/app/{router.tsx,routes.test.tsx}` e testes
- **Conclusão:** As quatro abas funcionam em `/reports`, e a área não aparece mais como "Em construção".
- **Testes:** Com MSW: três atalhos e o ativo; cada ordenação nas duas direções; total e falha só do total; inativo e arquivado; aviso de itens sem sugerido no singular e no plural, e ausente quando zero; links com período, situação e filtros; avisos de diferença; abas mantendo filtros e descartando página e ordenação; cada estado.
- **Commit:** `feat(reports): mostra produtos, canais e preços [T007]`
- **Evidência:** Três abas novas, `reportColumns`, `salesLink`, quatro rotas em lazy loading e `/reports` em `BUILT`; peças extras `ReportTable` e `TotalsFailure`. Em Sugerido × praticado, quando só há itens sem sugerido, o vazio diz "Nenhum item com preço sugerido no período.", texto que não está na spec §6. Verde: `lint`, `typecheck`, `format:check`, `vitest run` 2365/2365, `build` e `playwright test` 78/78.

## T008 — Exporta os relatórios em CSV

- **Status:** Concluída
- **Objetivo:** Levar os dados completos para a planilha.
- **Referências:** RF-013-08 a RF-013-12, RN-013-04, RN-013-09, RN-013-16, RN-013-17, CA-013-06 a CA-013-08, CA-013-12; plan §5 e §6
- **Dependências:** T007
- **Arquivos:** `src/features/reports/presentation/{reportCsv.ts,useExport.ts,ExportButton.tsx}`, as quatro páginas e testes
- **Conclusão:** Os seis arquivos têm as colunas da spec §8 e o nome da RF-013-10.
- **Testes:** Com MSW: conteúdo de cada arquivo; ordem da tela; mais de 1.000 itens; filtros aplicados; sem dados, com falha e com dados alterados, sem arquivo; botão desabilitado enquanto gera; sair da tela interrompe; nome antigo do produto no CSV de itens.
- **Commit:** `feat(reports): exporta os relatórios em CSV [T008]`
- **Evidência:** `reportCsv.ts`, `useExport.ts`, `ExportButton.tsx` e botões nas quatro abas; a Resumo tem três (resumo, evolução e itens vendidos). Nomes: `resumo`, `evolucao`, `produtos`, `canais`, `sugerido-praticado` e `itens-vendidos`. Os botões ficam no conteúdo, junto das mensagens, e não no `PageHeader`. Verde: `lint`, `typecheck`, `format:check` e `vitest run` 2382/2382.

## T009 — Valida no navegador, na imagem e documenta

- **Status:** Concluída
- **Objetivo:** Provar os números no banco real e registrar o uso.
- **Referências:** CA-013-01 a CA-013-16, RNF-013-01 a RNF-013-04; plan §8 a §10, P29, P30
- **Dependências:** T008
- **Arquivos:** `tests/e2e/{reports.spec.ts,fakeSupabase.ts}`, `tests/docker/reports.test.ts`, `README.md`, `docs/sdd/constitution.md`, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`
- **Conclusão:**
  - `build`, `test:e2e` e `test:docker` sem falhas e sem teste ignorado.
  - P29 resolvida. P30 fica aberta até o usuário conferir os arquivos no Excel; o roteiro da conferência é registrado aqui.
  - O README explica relatórios, filtros e CSV, e avisa que a imagem nova exige `db migrate`.
  - A constituição recebe só regras permanentes novas.
  - Status da 013 alterado para `in_validation` no índice.
- **Testes:** E2E: filtros, abas, link para vendas, download, uso só pelo teclado e 360 px sem rolagem lateral. Com Supabase local: somas iguais entre abas e ao dashboard; arquivo com mais de 1.000 itens, completo e com a mesma soma da tela; ordem por margem e por diferença igual à dos valores exibidos; conta desativada sem dados; CSP sem violação.
- **Commit:** `test(reports): valida os relatórios na imagem e documenta [T009]`
- **Evidência:** `reports.spec.ts`, `tests/docker/reports.test.ts`, `fakeSupabase.ts`, README, constituição, `architecture.md` (P29 resolvida) e índice. As abas do `SectionNav` passaram a quebrar de linha, porque a 360 px quebravam palavra por palavra (vale para todas as áreas). Verde: `lint`, `typecheck`, `format:check`, `vitest run` 2382/2382, `build`, `playwright test` 86/86, `test:docker` 102/102 e `test db` 806/806, sem teste ignorado.
- **Conferência no Excel (P30), pelo usuário:** 1) cadastrar um produto chamado `=1+1` com SKU `00123` e registrar uma venda concluída dele, em um projeto de testes; 2) em Relatórios, exportar os seis arquivos; 3) abrir cada um no Excel em português com duplo clique; 4) conferir colunas separadas, acentos, decimais com vírgula reconhecidos como número e datas; 5) conferir que `=1+1` e `00123` aparecem como texto; 6) somar Faturamento e Lucro de Produtos e comparar com o total da tela.

## Cobertura

| Requisitos | Tarefas |
| --- | --- |
| RF-013-01, RF-013-04 | T003, T006, T009 |
| RF-013-02, RF-013-03 | T002, T005, T006, T007, T009 |
| RF-013-05 | T004 a T007 |
| RF-013-06 | T007, T009 |
| RF-013-07 | T006 |
| RF-013-08 a RF-013-12 | T004, T005, T008, T009 |
| RF-013-13 | T001 |
| RN-013-01, RN-013-03, RN-013-10, RN-013-11 | T002, T009 |
| RN-013-02, RN-013-06, RN-013-07 | T002, T003, T006, T007 |
| RN-013-04, RN-013-05, RN-013-08 | T002, T006, T007, T008 |
| RN-013-09, RN-013-16, RN-013-17 | T004, T008 |
| RN-013-12, RN-013-13 | T002, T003, T006 |
| RN-013-14, RN-013-15 | T005, T007 |
| RNF-013-01 a RNF-013-04 | T002, T004 a T006, T009 |
| CA-013-01, CA-013-02, CA-013-10, CA-013-11 | T003, T006, T007, T009 |
| CA-013-03 a CA-013-05, CA-013-09, CA-013-12, CA-013-14 | T002, T007 a T009 |
| CA-013-06 a CA-013-08 | T004, T008, T009 |
| CA-013-13 | T009 |
| CA-013-15 | T001, T009 |
| CA-013-16 | T006, T007, T009 |
