# Plano técnico — 010

O SQL e as assinaturas abaixo são projeto, não código aplicado. Requisitos em [`spec.md`](spec.md).

## 1. Ideia central

O produto guarda o mesmo retrato da simulação, em três grupos de colunas:

| Grupo | Presença | Conteúdo |
| --- | --- | --- |
| Comercial | Sempre | Textos, custo, canal, taxas e preços |
| Dados técnicos | Todo ou nada | O que se digita para calcular |
| Composição | Todo ou nada; exige os técnicos | Parâmetros usados e componentes do custo |

O recálculo reaproveita `withSaved` e `planUpdate` da 009. Nenhuma fórmula é refeita.

**Dependência em um só sentido:** `products` importa de `simulations`, `pricing`, `channels`, `printers`, `materials` e `settings`; nenhuma delas importa `products`. O que o detalhe da simulação mostra sobre produtos entra por propriedades preenchidas em `app/router.tsx`, como já ocorre com o aviso de conexão do login.

## 2. Estrutura

```text
src/
├── app/router.tsx                              # altera: rotas e encaixes do detalhe da simulação
├── core/errors/errorMapper.ts                  # altera: erros do Storage
├── features/products/
│   ├── domain/
│   │   ├── entities.ts, ProductRepository.ts, CategoryRepository.ts, PhotoRepository.ts
│   │   ├── estimate.ts                         # margem e lucro pelo motor
│   │   ├── channelFees.ts                      # taxas atuais do canal e diferenças
│   │   ├── recalculate.ts                      # produto → planUpdate → antes e depois
│   │   ├── productFrom.ts                      # valores iniciais: simulação e cópia
│   │   └── photoRules.ts                       # formato, tamanho e dimensões
│   ├── data/                                   # mapper, datasource e repositório de produto,
│   │                                           #   categoria e foto
│   └── presentation/
│       ├── productKeys.ts, useProducts.ts, useCategories.ts, useProductPhoto.ts
│       ├── ProductListPage, NewProductPage, ProductDetailPage, EditProductPage, ProductActions
│       ├── form/                               # ProductForm, seções, schema, useSaveProduct
│       ├── cost/                               # RecalculateDialog, SetCostDialog, CostHistory
│       ├── photo/                              # PhotoField, ProductPhoto, resizePhoto
│       ├── categories/                         # CategoryListPage, CategoryDialog
│       └── origin/                             # OriginatedProducts, OriginDeleteNotice
├── features/simulations/
│   ├── domain/{savedValues,snapshot,entities}.ts          # alteram: tipos e extração (§4)
│   └── presentation/{SimulationDetailPage,SimulationActions}.tsx  # alteram: encaixes
└── testing/products/                           # cria: servidor simulado, fora da imagem
supabase/
├── migrations/<timestamp>_create_products.sql
├── migrations/<timestamp>_create_product_photos.sql
└── tests/13_products.test.sql, 14_product_photos.test.sql
tests/e2e/products.spec.ts, tests/docker/products.test.ts
```

## 3. Banco

`…padrão` são as colunas e o trigger `track_record` da constituição §5. Todo `check` recebe nome explícito.

### 3.1 Tabelas

```sql
create table public.product_categories (
  …padrão,
  name text not null check (name = btrim(name) and char_length(name) between 1 and 60)
);
create unique index product_categories_name_key on public.product_categories (lower(name));

create table public.products (
  …padrão,
  -- Comercial
  name text not null,                    -- 1 a 150, sem espaços nas pontas
  sku text,                              -- 1 a 50, sem espaços nas pontas
  description text, notes text,          -- 1 a 2000
  category_id uuid references public.product_categories (id) on delete set null,
  is_active boolean not null default true,
  simulation_id uuid references public.simulations (id) on delete set null,
  photo_id uuid,
  cost_origin text not null check (cost_origin in ('simulation', 'manual', 'recalculation')),
  unit_cost numeric not null check (unit_cost >= 0),
  sale_price numeric(12, 2) not null check (sale_price > 0),
  suggested_price numeric check (suggested_price >= 0),
  sales_channel_id uuid not null references public.sales_channels (id) on delete restrict,
  sales_channel_name text not null,
  commission_percent, tax_percent, fixed_fee, fixed_fee_basis, units_per_order,  -- como em simulations

  -- Dados técnicos: todos nulos ou todos preenchidos
  printer_id uuid references public.printers (id) on delete restrict,
  printer_name, pieces, print_minutes, preparation_minutes, finishing_minutes,
  assembly_minutes, failure_rate_percent, extra_costs,
  extra_costs_description text,          -- opcional, fora da contagem

  -- Composição: todos nulos ou todos preenchidos
  average_power_w, energy_tariff, printer_price, printer_lifespan_hours,
  maintenance_cost_per_hour, maintenance_source, packaging_per_piece, price_mode,
  adjusted_fields, rules_version, material_cost, energy_cost, depreciation_cost,
  maintenance_cost, failure_reserve_cost, labor_cost, packaging_cost, extras_cost,
  total_cost, total_weight_g, energy_kwh, cost_per_gram, cost_per_hour, minimum_price,
  labor_cost_per_hour, margin_percent, markup_percent   -- opcionais, com as regras de simulations
);
create unique index products_sku_key on public.products (lower(sku));
create index products_created_idx on public.products (created_at desc, id);
-- e um índice por FK: category_id, simulation_id, sales_channel_id, printer_id

create table public.product_materials (
  product_id uuid not null references public.products (id) on delete cascade,
  position smallint not null check (position >= 1),
  material_type_id, material_name, filament_roll_id, roll_label, weight_g,  -- como em simulation_materials
  cost_per_kg numeric check (cost_per_kg >= 0),          -- nulo sem composição
  primary key (product_id, position)
);
-- índices em material_type_id e filament_roll_id

create table public.product_cost_history (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products (id) on delete cascade,
  previous_cost numeric not null, new_cost numeric not null,
  reason text not null check (reason in ('manual', 'recalculation')),
  changed_at timestamptz not null default now(),
  changed_by uuid references public.profiles (id) on delete restrict
);
create index product_cost_history_product_idx
  on public.product_cost_history (product_id, changed_at desc, id);
```

Tipos, precisões e limites das colunas sem tipo acima são os de `simulations` e `simulation_materials`.

**Constraints de `products` entre colunas**

- `technical_check`: `num_nulls(…técnicos) in (0, total)`; `composition_check`: o mesmo na composição.
- `origin_check`: `(cost_origin = 'manual') = (total_cost is null)`.
- Composição exige dados técnicos e `suggested_price`.
- Com composição: soma dos componentes igual a `total_cost` e `unit_cost * pieces` igual a `total_cost`, com a tolerância de `simulations`. Isso impede trocar o custo sem recalcular ou descartar a composição.
- `commission_percent + tax_percent < 100`; taxa fixa maior que zero exige a forma; `units_per_order` só com `per_order`, mas pode ser nulo (RN-010-06).
- Modo de preço e valor da hora: as regras de `simulations`, só com composição.

`check` com nulo passa em silêncio: as condições usam `is null` e `num_nulls`, nunca comparação solta.

### 3.2 Histórico de custos

```sql
create function private.record_product_cost() returns trigger
  language plpgsql security definer set search_path = '' as $$
begin
  insert into public.product_cost_history (product_id, previous_cost, new_cost, reason, changed_by)
  values (new.id, old.unit_cost, new.unit_cost,
          case new.cost_origin when 'recalculation' then 'recalculation' else 'manual' end,
          new.updated_by);
  return null;
end $$;
revoke execute on function private.record_product_cost() from public, anon, authenticated;

create trigger products_cost_history after update on public.products
  for each row when (old.unit_cost is distinct from new.unit_cost)
  execute function private.record_product_cost();
```

`security definer` se justifica porque ninguém recebe `insert` no histórico: assim, nem uma chamada direta ao banco muda o custo sem registro ou forja um. A função só roda como trigger; a permissão já foi checada pela RLS do `update`. `updated_by` vem do `track_record`, que roda antes.

### 3.3 Funções

Todas em `plpgsql`, `security invoker`, `search_path` vazio, `execute` revogado de `public` e `anon`. Devolvem só o `id` (D39). As que recebem versão usam `for update`, `CF001` e `CF002`.

| Função | Efeito |
| --- | --- |
| `create_product(p_product jsonb, p_materials jsonb)` | Produto manual ou cópia, com materiais |
| `create_product_from_simulation(p_simulation_id uuid, p_version integer, p_product jsonb)` | Confere a versão, aprova se preciso e copia custo, taxas, técnicos, composição e materiais **dentro do banco**. De `p_product` lê só nome, SKU, textos, categoria, foto, situação e preço |
| `update_product(p_id uuid, p_version integer, p_product jsonb, p_materials jsonb)` | Dados comerciais e taxas. Técnicos e materiais só mudam com `cost_origin = 'manual'`. Ignora custo, origem, composição e simulação enviados |
| `recalculate_product(p_id uuid, p_version integer, p_product jsonb, p_materials jsonb)` | Custo, taxas, técnicos, composição e preço sugerido; `sale_price` só se enviado. Define `cost_origin = 'recalculation'` |
| `set_product_cost(p_id uuid, p_version integer, p_unit_cost numeric)` | Define o custo e `manual`, anula composição e preço sugerido, limpa `cost_per_kg` regravando os materiais |

- Lista de materiais vazia é válida só sem dados técnicos; as funções conferem as duas direções (`23514`).
- Copiar no banco, e não pelo navegador, garante o CA-010-01 e fecha a RN-010-05 em uma transação.
- Situação e exclusão são `update` por `id` e `version` e `delete` por `id`, com `.select('id')`.

### 3.4 Permissões

RLS em todas, `to authenticated`, com `(select private.is_active_user())`; `update` leva `using` e `with check`. `anon` não recebe nada.

| Objeto | `authenticated` |
| --- | --- |
| `product_categories`, `products` | `select`, `insert`, `update`, `delete` |
| `product_materials` | `select`, `insert`, `delete`; os dois últimos só com `products.updated_at = now()` (D59) |
| `product_cost_history` | `select` |
| As cinco funções | `execute` |

### 3.5 Fotos

```sql
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('product-photos', 'product-photos', false, 2097152, array['image/jpeg']);
```

- Policies em `storage.objects` para `select`, `insert` e `delete`, com `bucket_id = 'product-photos'` e usuário ativo. O `insert` exige o nome `<uuid>/full.jpg` ou `<uuid>/thumb.jpg`. Sem `update`: arquivo nunca é sobrescrito.
- `products.photo_id` é a pasta. Cada envio usa um `id` novo.
- Arquivos são apagados pela API do Storage, nunca por SQL, que deixaria o conteúdo órfão.

### 3.6 Efeitos em outras tabelas e specs

- Excluir categoria ou simulação dispara `update` nos produtos e aumenta a versão deles. Um formulário aberto recebe conflito; nenhum valor muda.
- **011:** referencia `products (id)` com `on delete restrict`, o que torna a exclusão `IN_USE`; acrescenta resumo de vendas, oferta de inativação e o CA-010-06 da entrada.
- **014:** soma à P12 `product_cost_history` e a condição de `updated_at` dos materiais. Fotos ficam fora do JSON (D11).

## 4. Domínio

```ts
// simulations: só tipos e extração, sem mudar comportamento
type CostingSnapshot = Omit<SimulationSnapshot, keyof SimulationDetails>;
savedValuesOf(costing: CostingSnapshot): SavedValues            // antes recebia Simulation
toCosting(draft, calculation): CostingSnapshot | null           // extraída de toSnapshot

// products/domain/entities.ts
type CostOrigin = 'simulation' | 'manual' | 'recalculation';
type ProductFees = { channelId; channelName; commission; tax; fixedFee: Decimal;
  fixedFeeBasis: FixedFeeBasis | null; unitsPerOrder: number | null };
type TechnicalMaterial = Omit<SnapshotMaterial, 'costPerKg'> & { costPerKg: Decimal | null };
type TechnicalData = { printerId; printerName; pieces; printMinutes; preparationMinutes;
  finishingMinutes; assemblyMinutes; failureRate; extraCosts; extraCostsDescription;
  materials: TechnicalMaterial[] };
type Product = RecordInfo & { name; sku; description; notes; category: { id; name } | null;
  isActive; simulation: { id; name } | null; photoId: string | null; costOrigin: CostOrigin;
  unitCost; salePrice: Decimal; suggestedPrice: Decimal | null; fees: ProductFees;
  technical: TechnicalData | null; costing: CostingSnapshot | null };

estimate(price: Decimal | null, unitCost: Decimal, fees: ProductFees): PricingResult<PriceEvaluation>
feesOf(channel: ChannelSummary, unitsPerOrder: number | null): ProductFees
feesChanged(saved: ProductFees, channel: ChannelSummary): boolean

planRecalculation(product: Product, current: SimulationSources, substitutes: Substitutes): {
  unavailable: Unavailable; changes: ParameterChange[]; kept: Parameter[];
  before: { unitCost; suggestedPrice; netMargin }; after: { unitCost; suggestedPrice;
    netMargin; netMarginAtSuggested } | null;
  issues: SimulationIssue[]; costing: CostingSnapshot | null }

checkPhoto(file: { type: string; size: number }): 'format' | 'size' | null
```

**`planRecalculation`**

1. Monta o rascunho dos dados técnicos. A reserva entra sempre como ajuste, para não ser trocada pela das configurações; a margem também, se houver composição. `unitsPerOrder` nulo entra como 1.
2. Camada salva: `savedValuesOf(costing)` com composição; sem ela, uma camada só com identificadores e nomes, que deixa cada valor vir do cadastro.
3. Chama `planUpdate`. Como a troca de canal descarta a margem (RN-009-10), a wrapper a devolve ao rascunho, chama `simulate` de novo e retira `margin` das mudanças.
4. `before` vem do que está salvo no produto, nunca de um novo cálculo.
5. As marcas de ajuste são as originais; canal trocado remove as de taxas. A reserva e a margem não ganham marca por causa do passo 1.
6. Margens usam `estimate` com o preço padrão atual; `netMarginAtSuggested` usa o novo preço sugerido.

`estimate` troca `unitsPerOrder` nulo por 1 antes de `evaluatePrice`.

## 5. Dados

```ts
interface ProductRepository {
  list(params: ProductListParams): Promise<Page<ProductSummary>>;
  get(id): Promise<Product | null>;
  costHistory(id, page): Promise<Page<CostChange>>;
  originatedFrom(simulationId): Promise<{ id; name; isActive }[]>;
  create(input: ProductInput): Promise<string>;
  createFromSimulation(source: Target, input: ProductDetails): Promise<string>;
  update(target: Target, input: ProductInput): Promise<string>;
  recalculate(target: Target, costing: CostingSnapshot, salePrice: Decimal | null): Promise<string>;
  setCost(target: Target, unitCost: Decimal): Promise<string>;
  setActive(target: Target, isActive: boolean): Promise<void>;
  remove(id): Promise<void>;
}
interface PhotoRepository {
  upload(photo: { full: Blob; thumb: Blob }): Promise<string>;   // devolve o photoId
  download(photoId, size: 'full' | 'thumb'): Promise<Blob>;
  remove(photoId): Promise<void>;
}
type ProductListParams = { search: string; category?: string | 'none'; status?: 'active' | 'inactive';
  sort: string; page: number };
```

- **DTOs** derivam de `database.types.ts`; decimais com `::text` (D34).
- **Busca:** `or` com `ilike` em `name` e `sku`. O termo passa por `escapeSearch` e vai entre aspas, porque vírgula e parêntese são sintaxe do `or` (P21).
- **Ordenação permitida:** `date`, `name`, `cost`, `price`, com `id` como desempate.
- **Categorias:** `list()` com a contagem de produtos, `create`, `rename`, `remove`.

| Situação | Código | Tratamento |
| --- | --- | --- |
| SKU ou nome de categoria repetido | `23505` → `DUPLICATE` | Mensagem no campo |
| Simulação alterada ou excluída antes de salvar | `CF001` ou `CF002` em `createFromSimulation` | Mensagens da spec §8 |
| Produto alterado ou excluído | `CF001`, `CF002` ou zero linhas | `ConflictDialog`, `ActionFailure` ou volta à lista |
| Item excluído ao gravar | `23503` → `MISSING_REFERENCE` | Mensagem e nova consulta das fontes |
| Storage: arquivo grande, formato, permissão, ausente | Códigos a confirmar (P22) | Mensagem no campo da foto |

### Gravação com foto

1. Reduz e envia os dois arquivos com `photoId` novo.
2. Grava o produto com esse `photoId`.
3. Só depois do sucesso, apaga os arquivos antigos.

Falha no passo 1 ou 2 apaga os novos, sem bloquear a tela se isso também falhar. Se a resposta do passo 2 se perder (`UNAVAILABLE`), nada é apagado: o banco pode ter gravado. Falha no passo 3 não vira erro para o usuário. Na cópia, a foto original é baixada e enviada como nova.

## 6. TanStack Query

| Consulta | Chave | `staleTime` |
| --- | --- | --- |
| Lista | `['products', 'list', params]` | 30 s, com `keepPreviousData` |
| Detalhe e edição | `['products', 'detail', id]` | 0 |
| Histórico | `['products', 'detail', id, 'costs', page]` | 0 |
| Originados | `['products', 'origin', simulationId]` | 0 |
| Categorias | `['product-categories']` | 30 s |
| Foto | `['product-photos', photoId, size]` | `Infinity`; o conteúdo de um `photoId` nunca muda |

- Toda gravação de produto invalida `['products']`. Criar de simulação invalida também `['simulations']`; excluir simulação, `['products']`.
- Gravação de categoria invalida `['product-categories']` e `['products']`.
- Encerrar a sessão limpa o cache, como hoje, inclusive as fotos.
- Sem cache otimista nem repetição automática de gravação (D35).

## 7. Rotas e telas

| Rota | Página | Proteção |
| --- | --- | --- |
| `/products` | `ProductListPage` | `ProtectedLayout` e RLS |
| `/products/new` (`?simulation=` ou `?from=`) | `NewProductPage` | Idem |
| `/products/categories` | `CategoryListPage` | Idem |
| `/products/:id` | `ProductDetailPage` | Idem |
| `/products/:id/edit` | `EditProductPage` | Idem |

Todas em lazy loading; `new` e `categories` vencem `:id`. `/products` entra em `BUILT`. Parâmetros da lista: `q`, `category`, `status`, `sort` e `page`. Com `simulation` e `from` juntos, vale `simulation`.

- **Formulário:** `useRecordForm`, schema Zod e `SimulationSources` para as escolhas. Origem simulação mostra custo, técnicos e taxas só para leitura; "Salvar" vira "Aprovar e salvar" se ela está Em análise. Margem e lucro recalculam ao digitar, em região `aria-live`.
- **Categoria:** `FilterSelect` ou seleção com "Nova categoria", que abre `CategoryDialog`, como `NewTypeDialog`.
- **Foto:** `PhotoField` valida, reduz e pré-visualiza. Escolher ou remover marca o formulário como alterado.
- **Exibição da foto:** `download` com o login, convertido em `data:` por `FileReader`. A CSP atual já permite `data:`; `blob:` e o domínio do Supabase exigiriam mudá-la.
- **Redução:** `createImageBitmap` e `canvas`, lado maior de 1.200 px e miniatura de 160 px, JPEG com qualidade 0,85, sem ampliar. A orientação da câmera é respeitada, e os metadados se perdem.
- **Recálculo:** `RecalculateDialog` com `ScrollLockOverlay`, reaproveitando `SubstituteFields` e `ChangeTable`. O plano mostrado é o gravado; se as fontes mudarem com ele aberto, mostra os valores novos antes de confirmar.
- **Detalhe:** composição pelos componentes de `simulations/presentation/result`, a partir de `costing`.
- **Detalhe da simulação:** recebe `renderProducts(simulation)` e `renderDeleteNotice(simulation)`. Sem conseguir contar os produtos, o aviso diz só que os originados serão mantidos; a exclusão não é bloqueada.

## 8. Tratamento de erro

Erro de consulta na própria tela, com "Tentar novamente"; erro de gravação no campo ou no topo, com o formulário preenchido; falha de renderização no `errorElement` da rota. Nenhuma mensagem do banco ou do Storage é exibida.

## 9. Testes

| Tipo | Cobertura |
| --- | --- |
| Unitário | `estimate` por forma de cobrança e unidades nulas; `feesChanged`; `planRecalculation` com cada parâmetro atualizado e cada um mantido, ajustados, primeira vez, substitutos, sem valor atual e com pendência; `checkPhoto` nos limites; mappers dos três grupos; schemas |
| Integração (MSW) | Lista, filtros e estados; criação manual, de simulação e cópia; edição, conflito e SKU repetido; recálculo confirmado e cancelado; custo informado; histórico; foto e cada ponto de falha; categorias; encaixes no detalhe da simulação |
| Banco (pgTAP) | Cada constraint e grupo; as cinco funções com sucesso, `CF001`, `CF002` e desfazer; histórico automático e gravação direta recusada; `set null` e `restrict`; cada operação permitida a usuário ativo e negada a `anon` e a conta desativada; policies do bucket |
| E2E (Playwright) | Simulação → produto → recálculo; manual; foto real em JPG, PNG e WebP; teclado; 360 px |
| Docker, com Supabase local | Custo exato da origem; retrato após mudar cadastros; endereço da foto sem login e com conta desativada; limite do bucket; CSP sem violação |

Os testes atuais de `simulations` passam sem mudar verificação: é a prova de que a extração não alterou nada.

## 10. Decisões e verificações

A T001 registra em `architecture.md`.

| ID | Decisão | Motivo |
| --- | --- | --- |
| D63 | Produto guarda o retrato em três grupos de colunas: comercial, técnico e composição. | Composição presente sempre explica o custo, garantido por `check`. |
| D64 | Produto criado de simulação é copiado dentro do banco, que também a aprova. | Precisão exata e aprovação só com o produto salvo. |
| D65 | Histórico de custos gravado por trigger `security definer`, sem `insert` para usuários. | Nenhuma mudança de custo escapa do registro. |
| D66 | Foto em bucket privado, baixada com login e exibida como `data:`. | Link assinado abre sem login até expirar; a CSP não muda. |
| D67 | Foto imutável: cada envio tem `id` novo, e a antiga só sai depois da gravação. | Falha nunca deixa o produto sem foto. |
| D68 | `products` depende de `simulations`, nunca o contrário; o roteador preenche os encaixes. | Evita dependência circular. |

| ID | Verificar | Se falhar |
| --- | --- | --- |
| P21 | O `or` com termo entre aspas trata vírgula, parêntese, aspas, `%`, `_` e `*` na busca. | Coluna gerada `search_text`, como nos rolos |
| P22 | Códigos de erro do Storage para tamanho, formato, permissão e ausência, com `upload`, `download` e `remove`. | Mapear pelo `status` |
| P23 | A migration cria bucket e policies em `storage` pela CLI, no local e com o usuário do `db migrate`. | Criar o bucket no comando `db migrate` do CLI |
| P24 | Conta desativada deixa de baixar foto já baixada antes, apesar do cache do Storage. | `cacheControl: '0'` no envio; se persistir, registrar o prazo do token como limite conhecido |

## 11. Riscos

- **Regressão nas simulações:** `savedValuesOf` e `toSnapshot` mudam de assinatura. A extração é feita sozinha, na T003.
- **Arquivos órfãos:** rede caída no meio da troca pode deixar arquivo sem produto. Custa espaço, não dados. Não há limpeza automática nesta versão.
- **Tráfego do plano gratuito:** a lista baixa até 20 miniaturas pequenas por página; a foto maior só abre no detalhe e no formulário.
- **`products` é larga:** cerca de 60 colunas. A alternativa, uma tabela 1:1, exigiria repetir a proteção de gravação conjunta.
- **P20 aberta:** o defeito dos campos decimais vale também para custo e preço do produto. Não é corrigido aqui.
- **Instalação existente:** a imagem nova exige `db migrate`. Sem ela, a área de produtos e a contagem no detalhe da simulação falham. O README avisa.
- **Projeto hospedado:** as migrations desde a 003 ainda não foram conferidas nele. A de fotos merece atenção, por mexer em `storage`.

## 12. Referências

- [Permissões do Storage por operação](https://supabase.com/docs/guides/storage/security/permissions)
- [Controle de acesso do Storage](https://supabase.com/docs/guides/storage/security/access-control)
- [Buckets](https://supabase.com/docs/guides/storage/buckets/creating-buckets) e [schema do Storage](https://supabase.com/docs/guides/storage/schema/design)
- [Download e links assinados](https://supabase.com/docs/guides/storage/serving/downloads)
- [Arquivo privado acessível após perder o acesso](https://supabase.com/kb/troubleshooting/storage-private-bucket-files-still-accessible-after-remove-access-or-logout)
