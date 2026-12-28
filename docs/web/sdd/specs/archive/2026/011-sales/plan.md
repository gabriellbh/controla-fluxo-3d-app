# Plano técnico — 011

O SQL e as assinaturas abaixo são projeto, não código aplicado. Requisitos em [`spec.md`](spec.md).

## 1. Ideia central

O motor calcula a venda e o rateio uma vez, no navegador. O banco guarda totais e rateio prontos, em centavos, e confere se fecham. Lista, totais, resumo do produto e as specs 012 e 013 apenas somam colunas.

**Dependência em um só sentido:** `sales` importa de `products`, `channels` e `pricing`; nenhuma delas importa `sales`. O resumo de vendas entra no detalhe do produto por propriedade preenchida em `app/router.tsx`, como na D68.

## 2. Estrutura

```text
src/
├── app/router.tsx                       # altera: rotas, BUILT e encaixe do detalhe do produto
├── features/pricing/domain/
│   ├── sale.ts                          # cria: evaluateSale e margem
│   └── allocate.ts                      # cria: rateio pelos maiores restos
├── features/products/
│   ├── domain/{entities,ProductRepository}.ts     # alteram: SellableProduct e consulta
│   ├── data/*                                      # alteram: consulta de vendáveis
│   └── presentation/{ProductDetailPage,ProductActions,useProducts}.ts(x)  # alteram
├── features/sales/
│   ├── domain/
│   │   ├── entities.ts, SaleRepository.ts
│   │   ├── saleDraft.ts                 # rascunho → motor → venda a gravar
│   │   ├── snapshot.ts                  # retrato de produto e canal; trocar item e canal
│   │   ├── refresh.ts                   # atualizar retrato e diferenças
│   │   └── copySale.ts
│   ├── data/                            # saleMapper, saleDatasource, saleRepository
│   └── presentation/
│       ├── saleKeys.ts, useSales.ts, labels.ts, saleColumns.tsx
│       ├── SaleListPage, SaleTotals, SaleFilters
│       ├── SaleDetailPage, SaleActions, CompleteDialog, CancelDialog
│       ├── NewSalePage, EditSalePage
│       ├── form/                        # SaleForm, ItemFields, ProductPicker, FeeFields,
│       │                                #   SaleSummary, schema, values
│       └── product/ProductSales.tsx     # encaixe no detalhe do produto
├── shared/ui/action-failure.tsx         # altera: rótulo da ação para IN_USE
└── testing/sales/                       # cria: servidor simulado, fora da imagem
supabase/
├── migrations/<timestamp>_create_sales.sql
└── tests/15_sales.test.sql
tests/e2e/sales.spec.ts, tests/docker/sales.test.ts
```

## 3. Banco

`…padrão` são as colunas e o trigger `track_record` da constituição §5. Todo `check` recebe nome explícito.

### 3.1 Tabelas

```sql
create table public.sales (
  …padrão,
  number bigint generated always as identity unique,
  sold_on date not null,
  status text not null check (status in ('pending', 'completed', 'cancelled')),
  cancel_reason text,                    -- 1 a 500, sem espaços nas pontas
  notes text,                            -- 1 a 2000

  sales_channel_id uuid not null references public.sales_channels (id) on delete restrict,
  sales_channel_name text not null,
  commission_percent numeric(5, 2) not null, tax_percent numeric(5, 2) not null,   -- >= 0
  fixed_fee numeric(8, 2) not null,                                                -- >= 0
  fixed_fee_basis text check (fixed_fee_basis in ('per_unit', 'per_order')),
  discount_percent numeric(5, 2),        -- 0 a 100; nulo quando informado em reais

  -- Totais em centavos; todos >= 0, menos profit
  units integer not null check (units >= 1),
  gross numeric(20, 2) not null, discount numeric(20, 2) not null, net numeric(20, 2) not null,
  commission numeric(20, 2) not null, tax numeric(20, 2) not null,
  fixed_fee_total numeric(20, 2) not null, product_cost numeric(20, 2) not null,
  extra_packaging numeric(12, 2) not null, shipping numeric(12, 2) not null,
  profit numeric(20, 2) not null
);
create index sales_sold_idx on public.sales (sold_on desc, number desc);
create index sales_channel_idx on public.sales (sales_channel_id);

create table public.sale_items (
  sale_id uuid not null references public.sales (id) on delete cascade,
  position smallint not null check (position between 1 and 100),
  product_id uuid not null references public.products (id) on delete restrict,
  product_name text not null, product_sku text,
  quantity integer not null check (quantity between 1 and 999999),
  unit_price numeric(12, 2) not null check (unit_price >= 0),
  unit_cost numeric not null check (unit_cost >= 0),
  list_price numeric(12, 2) not null, suggested_price numeric,
  estimated_unit_profit numeric not null,
  -- Rateio: as mesmas colunas de valor da venda
  gross, discount, net, commission, tax, fixed_fee_total, product_cost,
  extra_packaging, shipping, profit,     -- numeric(20, 2) not null
  primary key (sale_id, position)
);
create index sale_items_product_idx on public.sale_items (product_id, sale_id);
```

**Constraints entre colunas**

- Venda e item: `net = gross - discount`; `profit = net - commission - tax - fixed_fee_total - product_cost - extra_packaging - shipping`; `discount <= gross`.
- Item: `gross = quantity * unit_price`.
- `commission_percent + tax_percent < 100`; taxa fixa maior que zero exige a forma.
- `cancel_reason` só com `cancelled`.
- `completed_date_check`: `status <> 'completed' or sold_on <= (now() at time zone 'America/Sao_Paulo')::date` (P15).

### 3.2 Proteção da situação

```sql
create function private.guard_sale() returns trigger
  language plpgsql security invoker set search_path = '' as $$
begin
  if old.status = 'cancelled' or (old.status = 'completed' and new.status = 'pending') then
    raise exception using errcode = '23514', message = 'Sale status does not allow this change';
  end if;
  return new;
end $$;
create trigger sales_guard before update on public.sales
  for each row execute function private.guard_sale();
```

- A regra fica no trigger, e não no `using` do `update`: com ela na policy, o `for update` das funções não veria a venda cancelada e responderia "excluída" em vez de conflito.
- A exclusão fica na policy: `using (ativo and status <> 'completed')`.

### 3.3 Funções

Todas `security invoker`, `search_path` vazio, `execute` revogado de `public` e `anon`.

| Função | Efeito |
| --- | --- |
| `create_sale(p_sale jsonb, p_items jsonb) returns uuid` | Grava venda e itens. Recusa situação `cancelled` |
| `update_sale(p_id uuid, p_version integer, p_sale jsonb, p_items jsonb) returns uuid` | Trava, confere a versão (`CF001`, `CF002`), grava a venda e substitui os itens. Usada na edição e ao concluir com valores atualizados |
| `sales_totals(p_from date, p_to date, p_channel uuid, p_product uuid, p_status text)` | Uma linha por situação, concluída e pendente: vendas, unidades, recebido e lucro |
| `product_sales_summary(p_product uuid)` | Unidades, recebido, lucro e última data, somando os itens dele em vendas concluídas |

- `private.write_sale_items(p_id, p_items)`: lista de 1 a 100 itens, posição pela ordem, e **soma de cada coluna de valor e de `quantity` igual à da venda** (`23514`).
- `create_sale` lista as colunas no `insert`: `number` é `generated always`, então o `insert … select (v_row).*` usado em produtos seria recusado.
- As funções de soma devolvem decimais como `text`. Em JSON, um `numeric` viraria `number` no navegador (D34).
- Filtro por produto com `exists`, para não repetir a venda que tem o produto em duas linhas.
- Concluir sem atualizar e cancelar são `update` direto por `id` e `version`, com `.select('id')`.

### 3.4 Permissões

RLS nas duas tabelas, `to authenticated`, com `(select private.is_active_user())`; `update` leva `using` e `with check`. `anon` não recebe nada.

| Objeto | `authenticated` |
| --- | --- |
| `sales` | `select`, `insert`, `update`; `delete` só se não concluída |
| `sale_items` | `select`; `insert` e `delete` só com `sales.updated_at = now()` (D59) |
| As quatro funções | `execute` |

### 3.5 Efeitos em outras tabelas e specs

- Produto e canal usados em venda não podem mais ser excluídos (`23503` → `IN_USE`).
- **012 e 013:** somam `sales` e `sale_items`; a comparação da D9 usa `estimated_unit_profit × quantity`.
- **014:** soma à P12 o `number`, que só aceita valor com `overriding system value` e exige reposicionar a sequência; a condição de `updated_at` dos itens; e o trigger da situação.

## 4. Domínio

```ts
// pricing/domain/allocate.ts — valores em centavos; soma sempre igual a total
allocate(total: Decimal, bases: readonly Decimal[], quantities: readonly number[]): Decimal[]

// pricing/domain/sale.ts
type SaleDiscount = { mode: 'amount' | 'percent'; value: Decimal | null };
type SaleInput = { items: readonly { quantity: number | null; unitPrice: Decimal | null;
    unitCost: Decimal }[];
  discount: SaleDiscount; commission; tax; fixedFee: Decimal | null;
  fixedFeeBasis: FixedFeeBasis | null; extraPackaging; shipping: Decimal | null };
type SaleAmounts = { gross; discount; net; commission; tax; fixedFee; productCost;
  extraPackaging; shipping; profit: Decimal };
type SaleEvaluation = { units: number; totals: SaleAmounts; items: SaleAmounts[];
  margin: Decimal | null; isLoss: boolean };
evaluateSale(input: SaleInput): { ok: true; value: SaleEvaluation } | { ok: false; issues: SaleIssue[] }
effectiveMargin(profit: Decimal, net: Decimal): Decimal | null

// products/domain/entities.ts
type SellableProduct = { id; name; sku; isActive; unitCost; salePrice; suggestedPrice; fees };

// sales/domain
type ItemSnapshot = { productId; productName; productSku; unitCost; listPrice;
  suggestedPrice: Decimal | null; estimatedUnitProfit: Decimal };
snapshotOf(product: SellableProduct): ItemSnapshot          // lucro por products/domain/estimate
channelTerms(channel: ChannelSummary): ChannelTerms
toSaleInput(draft: SaleDraft): SaleInput
toSale(draft: SaleDraft, evaluation: SaleEvaluation): SaleWrite
refreshSale(sale: Sale, products, channel): { draft: SaleDraft; changes: SaleChange[];
  before: SaleEvaluation; after: SaleEvaluation }
copySale(sale: Sale, products, channel, today): { draft: SaleDraft; unavailable: Unavailable }
```

**`evaluateSale`**, com `core/decimalMath`:

1. Arredonda o bruto e o custo de cada item e soma os dois.
2. Calcula o desconto, arredondado; acima do bruto, devolve erro.
3. Rateia o desconto pelo bruto, o que dá o recebido de cada item.
4. Calcula comissão, imposto e taxa fixa sobre os totais e os rateia pelo recebido. A taxa por unidade é `taxa × quantidade` em cada item, sem rateio.
5. Rateia embalagem extra e frete pelo recebido.
6. O lucro, do item e da venda, é a subtração dos valores já arredondados.

**`allocate`:** parte inteira em centavos de `total × base ÷ soma`; os centavos restantes vão para as maiores frações, na ordem dos itens em empate. Com bases somando zero, usa as quantidades. Compara as frações pelo resto exato da divisão (`total × base` contra `soma`), não por uma dízima cortada.

Como o motor devolve lista de erros com campo e motivo (D52), a tela escolhe as mensagens. `evaluateSale` não usa `SaleFees.unitsPerOrder` (RN-011-09).

## 5. Dados

```ts
interface SaleRepository {
  list(params: SaleListParams): Promise<Page<SaleSummary>>;
  totals(filters: SaleFilters): Promise<{ completed: SaleTotals; pending: SaleTotals }>;
  get(id): Promise<Sale | null>;
  productSummary(productId): Promise<ProductSalesSummary>;
  create(sale: SaleWrite): Promise<string>;
  update(target: Target, sale: SaleWrite): Promise<string>;
  complete(target: Target, soldOn: string): Promise<void>;
  cancel(target: Target, reason: string | null): Promise<void>;
  remove(id): Promise<void>;
}
type SaleFilters = { from?: string; to?: string; product?: string; channel?: string;
  status?: 'pending' | 'completed' | 'cancelled' };
```

- `ProductRepository` ganha `sellable({ search })`, só ativos e no máximo 20, e `sellableByIds(ids)`, com inativos.
- DTOs derivam de `database.types.ts`; decimais com `::text`.
- **Lista:** `items:sale_items(product_name, quantity, position)` para mostrar os produtos e, com filtro, `match:sale_items!inner(product_id)` só para filtrar, sem esconder os outros itens (P25). Ordem fixa: `sold_on` e `number` decrescentes; `number` é único e serve de desempate.
- Lista e totais recebem o mesmo objeto de filtros.

| Situação | Código | Tratamento |
| --- | --- | --- |
| Venda alterada, cancelada ou excluída por outra pessoa | `CF001`, `CF002` ou zero linhas | `ConflictDialog`, `ActionFailure` ou volta à lista |
| Produto ou canal excluído ao gravar | `23503` → `MISSING_REFERENCE` | Mensagem e nova consulta das fontes |
| Exclusão sem linha afetada | Relê a venda: existe → `CONFLICT`; não → `NOT_FOUND` | `ActionFailure` |
| Excluir produto com venda | `23503` → `IN_USE` | Mensagem e "Inativar" |
| Data virou futura ou situação não permitida | `23514` | Mensagem geral, com o formulário preenchido |

## 6. TanStack Query

| Consulta | Chave | `staleTime` |
| --- | --- | --- |
| Lista | `['sales', 'list', params]` | 30 s, com `keepPreviousData` |
| Totais | `['sales', 'totals', filters]` | 30 s, com `keepPreviousData` |
| Detalhe e edição | `['sales', 'detail', id]` | 0 |
| Resumo do produto | `['sales', 'product', productId]` | 0 |
| Busca de vendáveis | `['products', 'sellable', search]` | 0 |
| Vendáveis por `id` | `['products', 'sellable-ids', ids]` | 0 |

- Toda gravação de venda invalida `['sales']`; a página não está nos filtros dos totais, então paginar não os consulta de novo.
- As gravações de produto já invalidam `['products']`.
- Sem cache otimista nem repetição automática de gravação (D35).

## 7. Rotas e telas

| Rota | Página | Proteção |
| --- | --- | --- |
| `/sales` | `SaleListPage` | `ProtectedLayout` e RLS |
| `/sales/new` (`?from=`) | `NewSalePage` | Idem |
| `/sales/:id` | `SaleDetailPage` | Idem |
| `/sales/:id/edit` | `EditSalePage` | Idem |

Todas em lazy loading. `/sales` entra em `BUILT`. Parâmetros da lista: `from`, `to`, `product`, `channel`, `status` e `page`; valor inválido é ignorado. Se `useListParams` não aceitar datas e `id` como filtro, ele é estendido sem mudar as listas atuais.

- **Formulário:** `useRecordForm`, schema Zod e lista de itens do React Hook Form. O retrato de cada item fica no estado do formulário, e um refetch não o troca.
- **`ProductPicker`:** combobox próprio, com busca atrasada, seguindo o padrão ARIA e sem camada que injete estilo (D36). Serve ao item e ao filtro; no filtro, inclui inativos.
- **`SaleSummary`:** recalcula ao digitar, em região `aria-live` com atraso, para não anunciar cada tecla.
- **Prejuízo:** `ConfirmDialog` antes de enviar.
- **`CompleteDialog`:** data, lucro e "Atualizar valores", que busca os cadastros e mostra as diferenças. Sem atualizar, chama `complete`; atualizado, `update` com situação concluída. Produto inativo e canal arquivado também são atualizados; canal sem configuração mantém as taxas salvas, e a tela informa.
- **Detalhe:** mostra só o que está salvo. As ações seguem a situação.
- **Detalhe do produto:** `ProductDetailPage` recebe `renderSales(product)`. `ActionFailure` ganha um rótulo opcional, com "Arquivar" como padrão.

## 8. Tratamento de erro

Erro de consulta na própria tela, com "Tentar novamente"; o dos totais não derruba a lista. Erro de gravação no campo ou no topo, com o formulário preenchido; falha de renderização no `errorElement` da rota. Nenhuma mensagem do banco é exibida.

## 9. Testes

| Tipo | Cobertura |
| --- | --- |
| Unitário | Exemplo de referência nas duas formas de taxa; `allocate` com empate, base zero, um item, 100 itens e soma sempre igual; desconto de 0%, 100% e acima do bruto; preço zero; prejuízo; retrato, troca de item e canal, atualização e cópia; mapper e schema |
| Integração (MSW) | Lista, filtros juntos, totais e estados; criar, editar, concluir, cancelar, excluir e duplicar; prejuízo; conflito; resumo e exclusão no produto |
| Banco (pgTAP) | Cada constraint; as funções com sucesso, `CF001`, `CF002` e desfazer; soma divergente recusada; transições; exclusão por situação; totais com produto repetido na venda; cada operação permitida a usuário ativo e negada a `anon` e a conta desativada |
| E2E (Playwright) | Login, venda com dois produtos, edição, conclusão, cancelamento e exclusão; teclado; 360 px |
| Docker, com Supabase local | Venda idêntica após mudar produto e canal; precisão do custo; CSP sem violação |

## 10. Decisões e verificações

A T001 registra em `architecture.md`. Se a 010 ocupar algum número ao terminar, a numeração continua do último usado.

| ID | Decisão | Motivo |
| --- | --- | --- |
| D69 | O cálculo da venda e o rateio ficam em `features/pricing/domain`. | Uma só fonte de contas (D50). |
| D70 | Totais e rateio são gravados em centavos; o banco confere as somas e não refaz as fórmulas. | Relatórios somam sem arredondar de novo, e a soma sempre fecha. |
| D71 | Transições de situação são protegidas por trigger, e a exclusão, por policy. | Valem fora da tela e mantêm a resposta de conflito correta. |
| D72 | O número da venda é `identity`, dado na criação. | Não se repete nem é reutilizado; saltos são aceitos. |
| D73 | `sales` depende de `products`; o roteador preenche o encaixe do detalhe. | Mesma regra da D68. |
| D74 | Vale o retrato mostrado ao salvar, sem conferir a versão do produto. | A pessoa grava o que viu; uma mudança de preço não interrompe a venda. |

| ID | Verificar | Se falhar |
| --- | --- | --- |
| P25 | A lista com `sale_items` embutida duas vezes, uma com `!inner`, devolve e conta cada venda uma vez, com todos os itens, inclusive com o produto repetido. | Função que devolve os `id` da página |
| P26 | `insert` por usuário comum funciona com `number` em `identity`, sem `grant` na sequência. | `grant usage` na sequência |

## 11. Riscos

- **Fórmula só no navegador:** um usuário ativo que chame o banco direto pode gravar valores que fecham, mas não seguem as taxas. É o mesmo limite aceito na D54.
- **Produto lido e gravado em momentos diferentes:** aceito pela D74.
- **P20 aberta:** digitar por cima de um campo decimal preenchido acrescenta ao número. Aqui afeta o preço sugerido de cada item, o campo mais usado da tela. Convém corrigi-la antes ou logo depois desta spec; não está incluída nas tarefas.
- **Instalação existente:** a imagem nova exige `db migrate`. Sem ela, falham a área de vendas e o resumo no produto.
- **Projeto hospedado:** as migrations desde a 003 ainda não foram conferidas nele.
