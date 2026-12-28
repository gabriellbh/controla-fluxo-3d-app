# Tarefas — 012

**Status final:** `completed` · **Concluída e arquivada em:** 25/12/2026, depois da reexecução das validações pelo `spec-react-archive`.

**Validação do arquivamento (25/12/2026, sobre `217370f`):** `format:check`, `lint`, `typecheck` e `build` sem falhas; `test` 2187/2187; `test:e2e` 70/70; no Supabase local, `db:reset` com as 15 migrations, `db:lint` sem apontamentos, `test:db` 764/764 e tipos gerados iguais aos versionados; `test:docker` 93/93. Nenhum teste desabilitado nos arquivos alterados pela spec. Antes do `db:reset`, o `test:db` teve 2 falhas (09 e 10), porque a versão dos cadastros iniciais do banco local já tinha mudado.

**Ressalvas:** nada foi conferido em projeto Supabase hospedado; a instalação existente precisa de `db migrate`. Teclado, 360 px e textos para leitor de tela têm teste, mas não houve auditoria completa de WCAG AA, como a de contraste.

Requisitos em [`spec.md`](spec.md) e projeto em [`plan.md`](plan.md).

**Pré-requisito:** 011 validada. Um commit por tarefa, na branch `feat/012-dashboard`. Status possíveis: Pendente, Em andamento, Bloqueada e Concluída. Registre em cada tarefa os arquivos alterados, os comandos executados e os resultados.

Toda tarefa termina com `lint`, `typecheck`, `format:check` e `test` sem falhas. A T001 também exige `db:reset`, `db:lint`, `test:db` e `db:types`.

A tela provisória continua no ar até a T007, que a troca de uma vez.

## T001 — Cria as funções de leitura

- **Status:** Concluída
- **Objetivo:** Somar os retratos no banco, sem limite de linhas.
- **Referências:** RF-012-04, RF-012-07, RN-012-01, RN-012-03, RN-012-04, RN-012-07, RN-012-08, CA-012-02, CA-012-05, CA-012-06, CA-012-08, CA-012-09, RNF-012-02, RNF-012-03; plan §3 e §9
- **Dependências:** nenhuma
- **Arquivos:** `supabase/migrations/<timestamp>_create_dashboard_functions.sql`, `supabase/tests/16_dashboard.test.sql`, `src/infrastructure/supabase/database.types.ts`, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`
- **Conclusão:**
  - Nomes de tabelas e colunas conferidos com a migration entregue pela 011; divergência registrada no `plan.md`.
  - D75 a D77 registradas; status da 012 alterado para `in_progress` no índice.
- **Testes:** pgTAP: concluída, pendente e cancelada nos valores do CA-012-02; venda com vários itens contada uma vez; lucro estimado com várias casas; empate de unidades e de faturamento; mesmo produto em duas linhas; produto renomeado e inativo; tabelas vazias com zero; 1.001 vendas; mudança no produto sem efeito nos lucros; `anon` recusado e conta desativada sem dados em cada função.
- **Commit:** `feat(database): cria as somas do dashboard [T001]`
- **Evidência:**
  - Arquivos: `supabase/migrations/20261225003000_create_dashboard_functions.sql`, `supabase/tests/16_dashboard.test.sql`, `database.types.ts`, `architecture.md` (D75–D77), `index.md` e `spec.md` (`in_progress`).
  - Nomes de `sales`, `sale_items`, `simulations` e `products` conferidos com as migrations entregues: sem divergência do plan §3.
  - Red observado: o teste falhou porque as funções não existiam.
  - `db:reset`, `db:lint` (sem achados), `test:db` (764, PASS), `db:types`, `typecheck`, `lint`, `format:check` e `test`: todos passaram.
  - Pré-requisito atendido: a 011 foi arquivada como `completed` em 24/12/2026 (`845500c`). A branch `feat/012-dashboard` parte desse commit.

## T002 — Define as regras do dashboard

- **Status:** Concluída
- **Objetivo:** Ter médias, diferença e primeiros passos em funções puras.
- **Referências:** RF-012-02, RF-012-08, RN-012-02, RN-012-06, CA-012-03, spec §7; plan §4
- **Dependências:** nenhuma
- **Arquivos:** `src/features/dashboard/domain/{entities,DashboardRepository,indicators,firstSteps}.ts` e testes
- **Conclusão:** O `domain/` não importa React, Supabase nem código de tela.
- **Testes:** Unitários: CA-012-03; média sem peças e sem unidades; preço médio com recebido zero; diferença positiva, negativa e zero, igual à dos valores exibidos; instalação nova com contagens zeradas, uma maior que zero e uma ausente; cada passo em `done`, `todo` e `unknown`, inclusive manutenção só da impressora, impressora completa que não é a padrão e tipo com custo sem rolo.
- **Commit:** `feat(dashboard): define indicadores e primeiros passos [T002]`
- **Evidência:**
  - Arquivos: `dashboard/domain/{entities,DashboardRepository,indicators,firstSteps}.ts` e testes.
  - Red observado: as duas suítes falharam por falta dos módulos. 22 testes.
  - `typecheck`, `lint`, `format:check` e `test`: todos passaram.

## T003 — Acessa os totais no Supabase

- **Status:** Concluída
- **Objetivo:** Repositório tipado e uma consulta por bloco.
- **Referências:** RF-012-09, RN-012-10, RNF-012-02; plan §5
- **Dependências:** T001, T002
- **Arquivos:** `src/features/dashboard/data/*`, `src/features/dashboard/presentation/{dashboardKeys,useDashboard,useSetup}.ts`, `src/testing/dashboard/*` e testes
- **Conclusão:** Nenhum DTO sai de `data/`. Nenhuma feature existente é alterada.
- **Testes:** Mapper com decimais além da precisão do `number`; com MSW, cada função com sucesso e falha, lista vazia de mais vendidos e releitura ao abrir; rolos e tipos consultados só em instalação nova.
- **Commit:** `feat(dashboard): acessa os totais [T003]`
- **Evidência:**
  - Arquivos: `dashboard/data/{dashboardMapper,dashboardDatasource,dashboardRepository}.ts`, `presentation/{dashboardKeys,useDashboard,useSetup}.ts`, `testing/dashboard/{fakeServer,msw}.ts` e testes.
  - Red observado: as duas suítes novas falharam antes da implementação.
  - Nenhuma feature existente foi alterada.
  - `typecheck`, `lint`, `format:check` e `test`: todos passaram.

## T004 — Mostra os indicadores e os lucros

- **Status:** Concluída
- **Objetivo:** Ler os números do negócio com a explicação de cada um.
- **Referências:** RF-012-01, RF-012-02, RF-012-07, RF-012-09, RN-012-02, RN-012-05, CA-012-02, CA-012-07, spec §4 e §8; plan §6
- **Dependências:** T003
- **Arquivos:** `src/features/dashboard/presentation/{Block,IndicatorCard,SalesIndicators,ProfitComparison,SimulationIndicators,ProductIndicator}.tsx`, `src/shared/lib/format.ts` (se faltar `formatCount`) e testes
- **Conclusão:** Todos os indicadores da §4 da spec aparecem com a explicação visível.
- **Testes:** Com MSW: valores e textos; médias com "—" e somas com zero; diferença acima, abaixo e igual, sem depender de cor; carregando, erro e nova tentativa por bloco; valor anterior mantido quando a releitura falha.
- **Commit:** `feat(dashboard): mostra indicadores e lucros [T004]`
- **Evidência:**
  - Arquivos: `dashboard/presentation/{Block,IndicatorCard,SalesIndicators,ProfitComparison,SimulationIndicators,ProductIndicator}.tsx`, `shared/lib/format.ts` (`formatCount`), `testing/dashboard/render.tsx` e testes.
  - Red observado: a suíte falhou por falta dos componentes.
  - Horas simuladas usam o `formatDuration` existente, sem separador de milhar.
  - `typecheck`, `lint`, `format:check` e `test`: todos passaram.

## T005 — Lista os registros recentes e os mais vendidos

- **Status:** Concluída
- **Objetivo:** Chegar rápido ao que mudou e ao que mais vende.
- **Referências:** RF-012-03, RF-012-04, RF-012-09, RN-012-07 a RN-012-09, spec §8; plan §5 e §6
- **Dependências:** T004
- **Arquivos:** `src/features/dashboard/presentation/{RecentSimulations,RecentSales,TopProducts}.tsx` e testes
- **Conclusão:** As listas recentes usam as consultas existentes, sem mudar as features de origem.
- **Testes:** Com MSW: no máximo 5 linhas e na ordem; links para detalhe e lista; venda cancelada e pendente identificadas; produto inativo identificado; cada estado vazio; falha de uma lista sem afetar as outras.
- **Commit:** `feat(dashboard): lista recentes e mais vendidos [T005]`
- **Evidência:**
  - Arquivos: `dashboard/presentation/{RecentSimulations,RecentSales,TopProducts,RecordList}.tsx` e testes.
  - Red observado: a suíte falhou por falta dos componentes.
  - As listas recentes usam `useSimulationList` e `useSaleList`; nenhuma feature de origem mudou.
  - `typecheck`, `lint`, `format:check` e `test`: todos passaram.

## T006 — Resume as configurações e guia a instalação nova

- **Status:** Concluída
- **Objetivo:** Mostrar os parâmetros em uso e o que falta para começar.
- **Referências:** RF-012-06, RF-012-08, RF-012-09, spec §7 e §8; plan §5 e §6
- **Dependências:** T004
- **Arquivos:** `src/features/dashboard/presentation/{SetupSummary,FirstSteps}.tsx` e testes
- **Conclusão:** `PendingList` é reaproveitada sem mudança de comportamento em Configurações.
- **Testes:** Com MSW: tudo configurado; cada parâmetro ausente; manutenção direta e por orçamento; sem impressora ou canal padrão, e com eles incompletos; cada passo pronto, a fazer e sem verificação, com o link certo; falha só do canal ou só da impressora.
- **Commit:** `feat(dashboard): resume configurações e primeiros passos [T006]`
- **Evidência:**
  - Arquivos: `dashboard/presentation/{SetupSummary,FirstSteps}.tsx` e testes.
  - Red observado: a suíte falhou por falta dos componentes.
  - `PendingList` foi reaproveitada sem alteração; "Canal padrão" aparece no resumo e nas pendências, com o mesmo nome de link.
  - `typecheck`, `lint`, `format:check` e `test`: todos passaram.

## T007 — Troca o painel provisório

- **Status:** Concluída
- **Objetivo:** Entregar a tela inicial completa.
- **Referências:** RF-012-05, RF-012-08 a RF-012-10, CA-012-01, CA-012-07, CA-012-10, spec §2 e §8; plan §2 e §6, D77
- **Dependências:** T005, T006
- **Arquivos:** `src/features/dashboard/presentation/DashboardPage.tsx`, `src/app/{router.tsx,routes.test.tsx}`, `tests/e2e/connection.spec.ts`; remove `src/app/DashboardPage.tsx`, `src/features/connection/presentation/ConnectionPage.tsx` e o que só ela usa
- **Conclusão:**
  - Não resta "Em construção" em `/`, nem código sem uso.
  - Os testes de conexão verificam o aviso com problema, a recuperação pelo teclado e a ausência do aviso quando tudo funciona.
- **Testes:** Com MSW: instalação nova sem indicadores nem pendências; com um registro, blocos normais; contagem com falha; primeira simulação salva troca os blocos; três atalhos; aviso de conexão. `test:e2e` sem falhas.
- **Commit:** `feat(dashboard): entrega a tela inicial [T007]`
- **Evidência:**
  - Arquivos: `dashboard/presentation/DashboardPage.tsx`, `app/router.tsx`, `testing/dashboard/app.ts`, `connection/presentation/ConnectionStatusView.tsx` (só o aviso); removidos `app/DashboardPage.tsx` e `ConnectionPage.tsx`. Testes ajustados: `App`, `AppShell`, `account`, `auth`, `routes`, `e2e/{connection,auth}.spec.ts`, `e2e/fakeSupabase.ts`, `docker/container.test.ts`.
  - Desvio registrado no plan: atalhos no conteúdo, e não no `PageHeader`.
  - Red observado: os 9 testes da página falharam antes da implementação.
  - `typecheck`, `lint`, `format:check`, `test`, `build` e `test:e2e` (63): todos passaram. `container.test.ts` roda no `test:docker` da T008.

## T008 — Valida no navegador, na imagem e documenta

- **Status:** Concluída
- **Objetivo:** Provar os números no banco real e registrar o uso.
- **Referências:** CA-012-01 a CA-012-10, RNF-012-01 a RNF-012-04; plan §8 e §10
- **Dependências:** T007
- **Arquivos:** `tests/e2e/{dashboard.spec.ts,fakeSupabase.ts}`, `tests/docker/dashboard.test.ts`, `README.md`, `docs/sdd/constitution.md`, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`
- **Conclusão:**
  - `build`, `test:e2e` e `test:docker` sem falhas e sem teste ignorado.
  - O README explica os indicadores e avisa que a imagem nova exige `db migrate`.
  - A constituição recebe só regras permanentes novas.
  - Status da 012 alterado para `in_validation` no índice.
- **Testes:** E2E: login em instalação nova, tela com dados, atalhos, falha e recuperação de um bloco, uso só pelo teclado e 360 px sem rolagem lateral. Com Supabase local: totais iguais aos da lista de vendas; lucros iguais após mudar o produto; conta desativada sem dados; CSP sem violação.
- **Commit:** `test(dashboard): valida o dashboard na imagem e documenta [T008]`
- **Evidência:**
  - Arquivos: `tests/e2e/dashboard.spec.ts`, `tests/docker/{dashboard,container}.test.ts`, `README.md`, `constitution.md` (uma regra: D75), `index.md` e `spec.md` (`in_validation`). `fakeSupabase.ts` mudou na T007 e `architecture.md` (D75–D77) na T001.
  - Na primeira execução do `test:docker`, 1 falhou: o Supabase falso de `container.test.ts` respondia `{}` às consultas que o dashboard passou a fazer. O falso foi corrigido para o formato do banco.
  - `db:reset`, `db:lint` (sem achados), `test:db` (764), `db:types` (sem diferença), `typecheck`, `lint`, `format:check`, `test` (2187), `build`, `test:e2e` (70) e `test:docker` (93): todos passaram.
  - Tudo contra o Supabase local; o projeto hospedado não foi tocado.

## Cobertura

| Requisitos | Tarefas |
| --- | --- |
| RF-012-01, RF-012-02, RF-012-07 | T001, T002, T004, T008 |
| RF-012-03, RF-012-04 | T001, T005, T008 |
| RF-012-05, RF-012-10 | T007, T008 |
| RF-012-06, RF-012-08 | T002, T006, T007, T008 |
| RF-012-09 | T003 a T008 |
| RN-012-01, RN-012-03, RN-012-04 | T001, T008 |
| RN-012-02, RN-012-05, RN-012-06 | T002, T004 |
| RN-012-07 a RN-012-09 | T001, T005 |
| RN-012-10 | T003, T007 |
| RNF-012-01 a RNF-012-04 | T001, T003, T008 |
| CA-012-01, CA-012-07, CA-012-10 | T004, T007, T008 |
| CA-012-02, CA-012-05, CA-012-06, CA-012-08, CA-012-09 | T001, T008 |
| CA-012-03 | T002, T008 |
| CA-012-04 | T008 |
