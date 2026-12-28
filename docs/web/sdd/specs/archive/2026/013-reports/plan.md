# Plano técnico — 013

O SQL e as assinaturas abaixo são projeto, não código aplicado. Requisitos em [`spec.md`](spec.md).

## 1. Ideia central

Uma função interna do banco define o recorte: itens de vendas concluídas, com os filtros. Todos os relatórios somam esse mesmo recorte, e por isso fecham entre si. O `domain/` resolve o período, calcula margens e médias e preenche os períodos zerados.

Somar itens equivale a somar vendas porque `private.write_sale_items` recusa venda cujos itens não fecham (D70).

**Dependência em um só sentido:** `reports` importa de `sales`, `products`, `channels` e `pricing`; nenhuma delas importa `reports`.

## 2. Estrutura

```text
src/
├── app/{router.tsx,routes.test.tsx}         # alteram: quatro rotas e BUILT
├── features/reports/
│   ├── domain/
│   │   ├── entities.ts, ReportRepository.ts
│   │   ├── period.ts                        # opções, limites e validação
│   │   ├── timeline.ts                      # agrupamento, pontos zerados, ordenação e escala
│   │   └── indicators.ts                    # taxas, custos, margem e comparação de preços
│   ├── data/                                # reportMapper, reportDatasource, reportRepository
│   └── presentation/
│       ├── reportKeys.ts, useReports.ts, useReportParams.ts, useExport.ts
│       ├── ReportLayout.tsx                 # título, abas, filtros, texto do recorte e aviso fixo
│       ├── ReportFilters.tsx, PeriodFilter.tsx, ExportButton.tsx
│       ├── OverviewPage.tsx, Summary.tsx, Timeline.tsx, TimelineChart.tsx
│       ├── ProductReportPage.tsx, ChannelReportPage.tsx, PriceReportPage.tsx
│       ├── reportColumns.tsx, salesLink.ts
│       └── reportCsv.ts                     # colunas de cada arquivo
├── features/dashboard/presentation/         # Block e IndicatorCard saem daqui
├── shared/lib/{csv,download}.ts             # cria
├── shared/lib/useListParams.ts              # altera: P27 e mudança de vários filtros
├── shared/ui/{block,indicator-card}.tsx     # movidos do dashboard
├── shared/ui/data-table.tsx                 # altera: linha de total opcional
└── testing/reports/                         # respostas MSW, fora da imagem

supabase/migrations/<timestamp>_create_report_functions.sql
supabase/tests/17_reports.test.sql           # segue o último número usado
tests/e2e/reports.spec.ts, tests/docker/reports.test.ts
```

`Block` e `IndicatorCard` são entregues pela 012. Eles vão para `shared/ui` porque nenhuma feature depende do dashboard (D76).

## 3. Banco

Só funções de leitura. Nenhuma tabela, coluna, policy ou índice novo.

### 3.1 Recorte comum

```sql
create function private.report_items(
  p_from date, p_to date, p_channel uuid, p_product uuid, p_category uuid, p_uncategorized boolean
) returns table (
  sale_id uuid, sale_number bigint, sold_on date, channel_id uuid, channel_name text,
  item_position smallint, product_id uuid, product_name text, product_sku text, category_id uuid,
  quantity integer, unit_price numeric, suggested_price numeric,
  gross numeric, discount numeric, net numeric, commission numeric, tax numeric,
  fixed_fee_total numeric, product_cost numeric, extra_packaging numeric, shipping numeric,
  profit numeric
)
language sql stable security invoker set search_path = '' as $$
  select …
    from public.sales s
    join public.sale_items i on i.sale_id = s.id
    join public.products p on p.id = i.product_id
   where s.status = 'completed'
     and s.sold_on between p_from and p_to
     and (p_channel is null or s.sales_channel_id = p_channel)
     and (p_product is null or i.product_id = p_product)
     and (p_category is null or p.category_id = p_category)
     and (not coalesce(p_uncategorized, false) or p.category_id is null)
$$;
```

### 3.2 Funções públicas

Todas recebem o recorte: `p_from` e `p_to` obrigatórios, os demais com padrão nulo ou falso.

| Função | Devolve |
| --- | --- |
| `report_summary` | Uma linha: `sales`, `units` (`bigint`); `net`, `commission`, `tax`, `fixed_fee_total`, `product_cost`, `extra_packaging`, `shipping`, `profit` (`text`) |
| `report_timeline(…, p_group text)` | Só períodos com venda: `bucket date`, `sales`, `units`, `net`, `profit`. `week` usa `date_trunc`, que começa na segunda; outro valor de `p_group` é recusado (`22023`) |
| `report_products` | Por produto: `product_id`, `name`, `sku`, `category_name`, `is_active`, `sales`, `units`, `net`, `fees`, `costs`, `profit`, `margin` |
| `report_channels` | Por canal: `channel_id`, `name`, `is_archived`, `sales`, `units`, `net`, `fees`, `costs`, `profit`, `margin` |
| `report_prices` | Por produto, só itens com sugerido: `product_id`, `name`, `is_active`, `units`, `net`, `suggested_total`, `suggested`, `practiced`, `difference`, `difference_percent` |
| `report_unpriced` | Uma linha: `items` e `units` sem preço sugerido |
| `report_sold_items` | Os itens do recorte, com a categoria atual |

- **Tabelas paginadas:** `report_products`, `report_channels`, `report_prices` e `report_sold_items` devolvem `numeric`. O `data/` lê com `coluna::text` e ordena pela coluna numérica (P28).
- `margin`, `suggested`, `practiced`, `difference` e `difference_percent` existem **só para ordenar**, como na D40. A tela calcula com o `domain/`, a partir das somas. `suggested` e `practiced` são arredondados a 2 casas antes da diferença, e um teste compara os dois lados.
- Divisor zero resulta em nulo, nunca em erro.
- `sales` é `count(distinct sale_id)`.
- `security invoker` e `search_path` vazio. `execute` revogado de `public` e `anon` e concedido a `authenticated`, inclusive em `private.report_items`, que as funções públicas chamam como o próprio usuário.

| Quem chama | Resultado |
| --- | --- |
| Usuário ativo | O recorte pedido |
| Conta desativada | Zeros e nenhuma linha, pela RLS das tabelas |
| `anon` | `42501` |

**Índices:** `sales_sold_idx` atende o período, e a chave primária de `sale_items`, a junção.

## 4. Domínio

```ts
// period.ts — datas em 'AAAA-MM-DD'; contas em UTC, sem fuso
type PeriodPreset = 'today' | '7d' | '30d' | 'month' | 'last-month' | 'year' | 'custom';
type DateRange = { from: string; to: string };
type PeriodIssue = 'incomplete' | 'inverted' | 'too_long';
resolvePeriod(input: { preset: PeriodPreset; from?: string; to?: string }, today: string):
  { ok: true; range: DateRange } | { ok: false; issue: PeriodIssue }

// timeline.ts
type Grouping = 'day' | 'week' | 'month';
availableGroupings(range: DateRange): Grouping[]                       // até 366 pontos
resolveGrouping(range: DateRange, chosen?: Grouping): Grouping
fillTimeline(range, grouping, points: TimelinePoint[]): TimelineRow[]  // zeros e limites cortados
sortTimeline(rows: TimelineRow[], sort: string): TimelineRow[]
chartBars(rows: TimelineRow[]): ChartBar[]                             // posições em %, como Decimal

// entities.ts
type ReportFilters = DateRange & { channel?: string; product?: string; category?: string }; // id ou 'none'
type Amounts = { sales: number; units: number; net: Decimal; fees: Decimal; costs: Decimal; profit: Decimal };
type ReportSummary = { sales; units: number; net; commission; tax; fixedFee; productCost;
  extraPackaging; shipping; profit: Decimal };
type ProductRow = Amounts & { id; name: string; sku; categoryName: string | null; isActive: boolean };
type ChannelRow = Amounts & { id; name: string; isArchived: boolean };
type PriceRow = { id; name: string; isActive: boolean; units: number; net; suggestedTotal: Decimal };

// indicators.ts
summarize(summary: ReportSummary): { fees: Decimal; costs: Decimal; margin: Decimal | null }
comparePrices(row: PriceRow): { suggested; practiced; difference: Decimal; percent: Decimal | null }

interface ReportRepository {
  summary(filters): Promise<ReportSummary>;
  timeline(filters, grouping): Promise<TimelinePoint[]>;
  products(filters, { sort, page }): Promise<Page<ProductRow>>;
  channels(filters, { sort, page }): Promise<Page<ChannelRow>>;
  prices(filters, { sort, page }): Promise<Page<PriceRow>>;
  unpriced(filters): Promise<{ items: number; units: number }>;
  allProducts / allChannels / allPrices(filters, sort, signal): Promise<Row[]>;
  soldItems(filters, signal): Promise<SoldItem[]>;
}
```

- Margem por `effectiveMargin`, do motor (D50). Contas só por `core/decimalMath` (D37).
- O limite de 10 anos é `fim < início + 10 anos`.
- "Hoje" entra por parâmetro, vindo de `todayInSaoPaulo`.

## 5. Dados

**Leitura completa (`fetchAll`, em `infrastructure/supabase/page.ts`):** lê blocos de 1.000 linhas com ordem total e `count: 'exact'`, e avança pela quantidade **recebida**, porque o projeto pode ter limite menor. Termina ao atingir o total. Se o total mudar entre blocos, um bloco vier vazio antes do fim ou uma chave se repetir, lança `AppError` de dados alterados. Assim nunca sai arquivo parcial (RF-013-12).

**Ordem total:** coluna escolhida, com nulos por último; desempate da RN-013-15; `id`. Nos itens, `sold_on`, `sale_number` e `item_position`. Só ordenações conhecidas chegam ao banco.

**`shared/lib/csv.ts`:** recebe colunas e linhas e devolve texto.

| Tipo | Saída |
| --- | --- |
| Texto | Entre aspas, com aspas internas duplicadas e a proteção da RN-013-09 |
| Decimal | Arredondado a 2 casas a partir do texto, com vírgula; negativo legítimo não é protegido |
| Inteiro e data | `1234` e `dd/mm/aaaa` |
| Não informado | Vazio |

O arquivo começa com BOM UTF-8, usa `;` e termina cada linha com CRLF. O cabeçalho traz a unidade, como `Faturamento (R$)` e `Margem (%)`.

**`shared/lib/download.ts`:** `Blob`, link temporário com `download` e revogação do endereço (P29).

| Situação | Código | Tratamento |
| --- | --- | --- |
| Migration não aplicada | `PGRST202` | Mensagem geral no bloco |
| Sem permissão ou sessão | `42501`, 401 | O tratamento existente |
| Período fora do permitido | — | Recusado no `domain/`, sem consulta |
| Dados mudaram na exportação | `AppError` própria | Mensagem da spec §6, sem arquivo |

## 6. TanStack Query

| Consulta | Chave |
| --- | --- |
| Resumo | `['reports', 'summary', filters]` |
| Evolução | `['reports', 'timeline', filters, grouping]` |
| Produtos, canais e preços | `['reports', 'products' \| 'channels' \| 'prices', filters, sort, page]` |
| Sem sugerido | `['reports', 'unpriced', filters]` |

- `staleTime: 0` e `keepPreviousData`: abrir a aba relê, e nenhuma gravação precisa conhecer os relatórios (mesma regra da D76).
- `filters` leva as datas já resolvidas. Período inválido desativa as consultas.
- A linha de total de Produtos e Canais usa a consulta do resumo. Se só ela falhar, a tabela aparece sem total, com o aviso e a nova tentativa.
- A exportação é uma `useMutation` sem repetição automática, com os filtros do clique. Sair da tela a interrompe, e nenhum arquivo é baixado.

## 7. Rotas e telas

Quatro rotas em lazy loading, sob `ProtectedLayout`, com `pageError`. A proteção equivalente no banco é a RLS. `/reports` entra em `BUILT`.

| Parâmetro | Valores |
| --- | --- |
| `period` | Opções da spec §7; `month` não aparece no endereço |
| `from`, `to` | Só com `period=custom` |
| `channel`, `product`, `category` | `id`; `category` aceita `none` |
| `group` | `day`, `week`, `month`; só em `/reports` |
| `sort`, `page` | Por aba |

- Valor inválido é ignorado. Cada tela usa **uma** instância de `useListParams`, para que filtros, ordenação e página não concorram.
- **Abas:** `SectionNav` com links que levam período e filtros e descartam `group`, `sort` e `page`. Não é preciso alterar o componente.
- **`useListParams` (P27):** o `setSearchParams` do React Router não enfileira mudanças, como diz a [documentação](https://reactrouter.com/api/hooks/useSearchParams). O hook passa a guardar os últimos parâmetros pedidos, aplica a próxima mudança sobre eles e os sincroniza quando o endereço muda, inclusive por voltar e avançar. Ganha `setFilters(changes)`, que muda vários de uma vez.
- **`PeriodFilter`:** seletor; em "Personalizado", dois `DateFilter` preenchidos com o intervalo em uso.
- **`ReportFilters`:** reaproveita `ProductFilter`, `useChannelOptions`, `useCategories` e `FilterSelect`. A falha de uma consulta desativa só o filtro dela.
- **Texto do recorte:** datas e nomes dos filtros. Um `id` que não existe mais aparece como "não encontrado", e "Limpar filtros" preserva o período.
- **`DataTable`:** propriedade opcional `totals`, por coluna: rodapé na tabela larga e último cartão no celular, com o rótulo "Total do período". Sem ela, nada muda.
- **Evolução:** todos os pontos já estão na tela por causa do gráfico; ordenar e paginar a tabela é local, com `sort` e `page` no endereço.
- **`TimelineChart`:** SVG com duas barras por ponto, posições em atributos (D58) e linha de zero para o prejuízo. As séries diferem em cor e preenchimento, com legenda. Com muitos pontos, rola dentro da própria área, que recebe foco. Tem nome acessível e aponta para a tabela.
- **Links para as vendas:** montados por `salesLink`; o nome acessível inclui o produto ou canal.

## 8. Testes

| Tipo | Cobertura |
| --- | --- |
| Unitário | Cada opção de período em virada de mês, de ano e ano bissexto; limites de 31, 180, 366 e 10 anos; CA-013-01, CA-013-02, CA-013-10 e CA-013-11; escala com prejuízo e tudo zero; CSV com acento, `;`, aspas, quebra de linha, fórmulas, SKU numérico, negativo e decimal além do `number`; `fetchAll` com bloco menor, total alterado e chave repetida |
| Integração (MSW) | Quatro telas nos quatro estados; filtros juntos; abas; período inválido sem consulta; ordenação e página; totais com falha isolada; exportação com sucesso, vazia, com falha e interrompida; dois filtros em sequência |
| Banco (pgTAP) | Situações; limites inclusivos; cada filtro e todos juntos; produto em duas linhas; renomeado, inativo, arquivado e sem categoria; somas iguais entre as funções; divisor zero; semana na segunda; sem sugerido; usuário ativo, `anon` e conta desativada em cada função |
| E2E (Playwright) | Filtros, abas, link para vendas, download, teclado e 360 px |
| Docker, com Supabase local | CA-013-04, CA-013-07 e CA-013-13; margem do banco na mesma ordem da tela; download sem violação de CSP; conta desativada |
| Manual, pelo usuário | Abrir os arquivos no Excel em português (P30) |

## 9. Decisões e verificações

A T002 registra em `architecture.md`. Se a 012 ocupar outros números, a numeração continua do último usado.

| ID | Decisão | Motivo |
| --- | --- | --- |
| D78 | Todos os relatórios somam os itens de um só recorte, `private.report_items`. | Filtros definidos uma vez; os totais sempre fecham. |
| D79 | Razões calculadas no banco servem só para ordenar; a tela calcula a partir das somas. | Ordenar com paginação sem criar outra fonte de contas (D40, D50). |
| D80 | A exportação lê em blocos, confere o total e falha inteira se os dados mudarem. | Um arquivo incompleto não pode parecer completo. |
| D81 | CSV gerado no navegador, sem biblioteca, com tabulação contra fórmulas. | O alvo é o Excel, para o qual a [OWASP](https://owasp.org/www-community/attacks/CSV_Injection) indica a tabulação. |
| D82 | O endereço guarda a opção de período, e não as datas dela. | Um link salvo acompanha o calendário. |

| ID | Verificar | Se falhar |
| --- | --- | --- |
| P28 | Pelo `supabase-js`, uma função que devolve tabela aceita `coluna::text`, ordena pela coluna numérica e aceita `range` e `count: 'exact'`, inclusive além do fim. | A função recebe ordenação, limite e deslocamento e devolve texto e total |
| P29 | O download por `Blob` funciona na imagem, sem violar a CSP. | Endereço `data:` no link; a CSP não muda |
| P30 | O Excel em português abre os arquivos com um duplo clique e mostra `=1+1` e `00123` como texto. | Rever a RN-013-09 com o usuário |

## 10. Riscos

- **012 ainda em implementação:** `Block`, `IndicatorCard` e `formatCount` podem mudar. A T004 confere antes de movê-los.
- **`useListParams` é usado por todas as listagens:** a T001 vai sozinha em um commit, com a suíte inteira.
- **Tabulação no CSV:** fica no valor da célula. Quem importar o arquivo em outro sistema pode precisar removê-la.
- **Exportação muito grande:** é montada na memória do navegador. Não há limite definido; o volume previsto é de milhares de itens.
- **Leituras em momentos diferentes:** uma venda gravada durante a abertura pode aparecer em um bloco e não em outro, até a releitura.
- **Instalação existente:** a imagem nova exige `db migrate`.
- **Projeto hospedado:** as migrations desde a 003 ainda não foram conferidas nele.
