# Plano técnico — 012

O SQL e as assinaturas abaixo são projeto, não código aplicado. Requisitos em [`spec.md`](spec.md).

## 1. Ideia central

O banco soma os retratos já gravados e devolve uma linha por assunto. O `domain/` calcula médias e diferença. Cada bloco da tela tem a própria consulta, e por isso falha sozinho.

**Dependência em um só sentido:** `dashboard` importa de `simulations`, `sales`, `settings`, `channels`, `printers` e `materials`; nenhuma delas importa `dashboard`.

**Base:** as tabelas `sales` e `sale_items` são as do [plano da 011](../011-sales/plan.md), ainda não implementado. A T001 confere os nomes contra a migration entregue antes de escrever as funções.

## 2. Estrutura

```text
src/
├── app/
│   ├── router.tsx                    # altera: página e aviso de conexão
│   ├── routes.test.tsx               # altera: fim do painel provisório
│   └── DashboardPage.tsx             # remove
├── features/connection/presentation/ConnectionPage.tsx   # remove, com o que só ela usa
├── features/dashboard/
│   ├── domain/
│   │   ├── entities.ts, DashboardRepository.ts
│   │   ├── indicators.ts             # médias e diferença
│   │   └── firstSteps.ts             # instalação nova e situação dos passos
│   ├── data/                         # dashboardMapper, dashboardDatasource, dashboardRepository
│   └── presentation/
│       ├── DashboardPage.tsx, dashboardKeys.ts, useDashboard.ts, useSetup.ts
│       ├── Block.tsx                 # título, esqueleto, erro e nova tentativa
│       ├── IndicatorCard.tsx, SalesIndicators.tsx, ProfitComparison.tsx
│       ├── SimulationIndicators.tsx, ProductIndicator.tsx
│       ├── RecentSimulations.tsx, RecentSales.tsx, TopProducts.tsx
│       └── SetupSummary.tsx, FirstSteps.tsx
└── testing/dashboard/                # respostas MSW

supabase/migrations/<timestamp>_create_dashboard_functions.sql
supabase/tests/16_dashboard.test.sql
```

O número do teste pgTAP segue o último usado pela 011.

## 3. Banco

Só funções de leitura. Nenhuma tabela, coluna, policy ou índice novo.

```sql
create function public.dashboard_sales()
returns table (registered bigint, completed bigint, pending bigint, units bigint,
  net text, profit text, estimated_profit text, pending_net text)
language sql stable security invoker set search_path = '' as $$
  select count(*),
    count(*) filter (where s.status = 'completed'),
    count(*) filter (where s.status = 'pending'),
    coalesce(sum(s.units) filter (where s.status = 'completed'), 0),
    coalesce(sum(s.net) filter (where s.status = 'completed'), 0)::text,
    coalesce(sum(s.profit) filter (where s.status = 'completed'), 0)::text,
    (select coalesce(sum(i.quantity * i.estimated_unit_profit), 0)::text
       from public.sale_items i join public.sales c on c.id = i.sale_id
       where c.status = 'completed'),
    coalesce(sum(s.net) filter (where s.status = 'pending'), 0)::text
  from public.sales s
$$;
```

| Função | Devolve |
| --- | --- |
| `dashboard_sales()` | Uma linha, acima |
| `dashboard_simulations()` | Uma linha: `simulations`, `pieces`, `print_minutes` (`bigint`), `total_cost` e `energy_kwh` (`text`) |
| `dashboard_products()` | Uma linha: `products` e `active` (`bigint`) |
| `dashboard_top_products()` | Até 5 linhas: `product_id`, `name`, `is_active`, `units` (`bigint`), `net` (`text`) |

- O lucro estimado sai na mesma instrução dos demais totais, e por isso os dois lucros cobrem as mesmas vendas. Ele não vem de um `join` com `sales` na consulta principal, que repetiria a venda a cada item.
- `dashboard_top_products` soma `sale_items` de vendas concluídas por `product_id`, busca o nome em `products` e ordena por `sum(quantity) desc, sum(net) desc, name, id`, comparando números, não texto.
- Decimais saem como `text` (D34). Contagens e minutos são inteiros abaixo do limite exato do `number`.
- `execute` revogado de `public` e `anon` e concedido a `authenticated`.

| Quem chama | Resultado |
| --- | --- |
| Usuário ativo | Totais de todos os registros |
| Conta desativada | Zeros e nenhuma linha, pela RLS das tabelas |
| `anon` | `42501` |

**Índices:** as somas leem as tabelas inteiras por definição. `sale_items_product_idx` e a chave primária da 011 bastam para o volume previsto.

## 4. Domínio

```ts
type SalesTotals = { registered: number; completed: number; pending: number; units: number;
  net: Decimal; profit: Decimal; estimatedProfit: Decimal; pendingNet: Decimal };
type SimulationTotals = { simulations: number; pieces: number; printMinutes: number;
  totalCost: Decimal; energyKwh: Decimal };
type ProductTotals = { products: number; active: number };
type TopProduct = { id: string; name: string; isActive: boolean; units: number; net: Decimal };

interface DashboardRepository {
  sales(): Promise<SalesTotals>;
  simulations(): Promise<SimulationTotals>;
  products(): Promise<ProductTotals>;
  topProducts(): Promise<TopProduct[]>;
}

// indicators.ts
averagePrice(totals: SalesTotals): Decimal | null            // null sem unidades
averageCost(totals: SimulationTotals): Decimal | null        // null sem peças
compareProfits(totals: SalesTotals): { estimated: Decimal; actual: Decimal; difference: Decimal }

// firstSteps.ts — undefined: ainda sem resposta ou com falha
isNewInstallation(counts: { simulations?: number; products?: number; sales?: number }): boolean | undefined
type StepState = 'done' | 'todo' | 'unknown';
costsStep(settings?: Settings, printers?: PrinterOption[]): StepState
printerStep(printers?: PrinterOption[]): StepState
filamentStep(rolls?: RollOption[], types?: MaterialTypeSummary[]): StepState
```

- Contas só por `core/decimalMath` (D37). `compareProfits` arredonda os dois lucros a centavos antes de subtrair.
- `isNewInstallation` devolve `false` assim que uma contagem for maior que zero, mesmo sem as outras; `true` só com as três em zero.
- `costsStep` usa `resolveMaintenance` e `printerStep` usa `missingForSimulation`, que já existem.
- `filamentStep` é `done` se qualquer fonte bastar, mesmo com a outra em falha; `todo` exige as duas respostas.

## 5. Dados e consultas

O repositório chama as funções por `rpc`; as de uma linha usam `.single()`. DTOs derivam de `database.types.ts`, e falhas saem como `AppError`.

| Bloco | Consulta | Chave |
| --- | --- | --- |
| Vendas e lucros | `dashboard_sales` | `['dashboard', 'sales']` |
| Simulações | `dashboard_simulations` | `['dashboard', 'simulations']` |
| Produtos | `dashboard_products` | `['dashboard', 'products']` |
| Mais vendidos | `dashboard_top_products` | `['dashboard', 'top-products']` |
| Últimas simulações | `useSimulationList`, ordem `-date`, página 1 | A existente |
| Últimas vendas | Hook da lista de vendas da 011, sem filtro, página 1 | A existente |
| Configurações | `useSettings`, `useDefaultChannel` e impressoras ativas | As existentes |
| Primeiros passos | As de configurações, rolos ativos e tipos com custo | As existentes |

- As listas recentes mostram as 5 primeiras linhas da página de 20, sem consulta nova no banco.
- Impressoras, rolos e tipos usam as mesmas chaves e repositórios de `useSimulationSources`, em consultas separadas: aquele hook só entrega o conjunto completo, e uma falha derrubaria o bloco.
- Rolos e tipos só são consultados em instalação nova.
- Consultas `['dashboard']` têm `staleTime: 0`: abrir a tela relê tudo, e nenhuma feature precisa invalidá-las. O valor anterior aparece enquanto a resposta não chega; se a releitura falhar, ele continua, com o aviso de erro no bloco.
- Nenhuma gravação, portanto sem mutation nem cache otimista.

## 6. Rota e tela

`/` continua em lazy loading, sob `ProtectedLayout`, com `pageError` como `errorElement`. A proteção equivalente no banco é a RLS das tabelas. A página não tem parâmetros de URL.

- `DashboardPage` recebe `notice`, preenchido no roteador com `ConnectionNotice`, como já ocorre no `LoginPage`.
- **`Block`:** seção com `h2`, esqueleto com `role="status"`, erro com `mapError` e botão. O nome acessível do botão inclui o bloco, por exemplo "Tentar novamente: Vendas". `QueryState` não serve, porque cria o título da página.
- **`IndicatorCard`:** par `dt`/`dd` com valor e explicação. Sem dica ao passar o mouse.
- **`ProfitComparison`:** usa `SignedAmount` nos dois lucros. A diferença não é lucro nem prejuízo: leva sinal e o texto "acima do estimado" ou "abaixo do estimado".
- **`SetupSummary`:** resumo compacto, seguido de `PendingList` da 006, omitida em instalação nova. Reaproveita `generalMaintenance` e `pendingItems`.
- **Atalhos:** links no `PageHeader`; "Nova simulação" é a principal.
  - Implementado (T007) como `nav` "Atalhos" no conteúdo, abaixo do aviso de conexão: é a ordem da spec §8, e três botões não cabem no cabeçalho a 360 px.
- **Formatos:** `formatMoney`, `formatDuration`, `formatEnergy` e `formatDate`. Contagem usa separador de milhar; se a 011 não tiver criado `formatCount`, ele entra em `shared/lib/format`.
- Enquanto `isNewInstallation` for `undefined`, a tela mostra os blocos normais em carregamento ou erro.

## 7. Tratamento de erro

Erro de consulta fica no bloco. Sem a migration aplicada, só os blocos das quatro funções falham. Falha de renderização vai para o `errorElement`. Nenhuma mensagem do banco é exibida.

## 8. Testes

| Tipo | Cobertura |
| --- | --- |
| Unitário | Médias com e sem dados; CA-012-03; diferença positiva, negativa e zero com lucro estimado de várias casas; instalação nova com cada combinação de contagens e falhas; cada passo em `done`, `todo` e `unknown`; mapper |
| Integração (MSW) | Tela completa, vazia e nova; falha e recuperação de cada bloco; situação das vendas; produto inativo; configurações sem padrão e incompletas; aviso de conexão só com problema |
| Banco (pgTAP) | Totais por situação; venda com vários itens sem repetição; ordem e desempates; produto renomeado, inativo e repetido na venda; tabelas vazias; mais de 1.000 vendas; acesso de usuário ativo, `anon` e conta desativada |
| E2E (Playwright) | Instalação nova, tela com dados, atalhos, falha de um bloco, teclado e 360 px |
| Docker, com Supabase local | Totais iguais aos de `sales_totals`; lucros iguais após mudar o produto; conta desativada; CSP sem violação |

## 9. Decisões

A T001 registra em `architecture.md`. Se a 011 ocupar outros números ao terminar, a numeração continua do último usado.

| ID | Decisão | Motivo |
| --- | --- | --- |
| D75 | Indicadores vêm de funções de leitura, uma por bloco, que devolvem somas; a divisão fica no `domain/`. | Sem limite de linhas, com falha isolada e uma só aritmética. |
| D76 | `dashboard` depende das outras features, e nenhuma depende dele; as consultas dele são relidas ao abrir. | Nenhuma gravação precisa conhecer o dashboard. |
| D77 | O status de conexão aparece só em caso de problema. | Quando tudo funciona, ele não ajuda quem usa a tela inicial. |

## 10. Riscos

- **011 ainda não implementada:** mudança em `sales`, `sale_items`, `sales_totals` ou no hook da lista exige rever as §§3 e 5 antes da T001.
- **Blocos lidos em momentos diferentes:** uma venda gravada durante a abertura pode aparecer na lista e ainda não no total. A releitura seguinte corrige.
- **Conta desativada com a tela aberta:** a RLS responde com zeros, não com erro. A tela pode mostrar uma instalação nova até a sessão ser encerrada; nenhum dado é exposto.
- **Instalação existente:** a imagem nova exige `db migrate`.
- **Projeto hospedado:** as migrations desde a 003 ainda não foram conferidas nele.
