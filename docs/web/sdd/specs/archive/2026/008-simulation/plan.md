# Plano técnico — 008

O SQL e as assinaturas abaixo são projeto, não código aplicado.

## 1. Estrutura

```text
src/
├── app/router.tsx                      # altera: três rotas de /simulations
├── features/simulations/
│   ├── domain/
│   │   ├── entities.ts                 # rascunho, fontes, cálculo, retrato, resumo
│   │   ├── SimulationRepository.ts
│   │   ├── simulate.ts                 # sugeridos + ajustados → motor
│   │   ├── compareChannels.ts
│   │   └── snapshot.ts                 # cálculo → retrato
│   ├── data/{simulationMapper,simulationDatasource,simulationRepository}.ts
│   └── presentation/
│       ├── simulationKeys.ts, useSimulations.ts, useSimulationSources.ts
│       ├── result/   # números principais, tabela, gráfico; usados no formulário e no detalhe
│       ├── form/     # schema, leitura ao digitar, textos das pendências, seções, comparação
│       └── SimulationListPage.tsx, SimulationDetailPage.tsx, NewSimulationPage.tsx
├── features/pricing/domain/rulesVersion.ts   # cria: PRICING_RULES_VERSION = 1
├── features/{printers,materials,channels}/   # altera: consultas para escolha (§4)
└── testing/simulations/                # cria: servidor simulado, fora da imagem
supabase/
├── migrations/<timestamp>_create_simulations.sql
└── tests/11_simulations.test.sql
tests/
├── e2e/simulations.spec.ts
└── docker/simulations.test.ts
```

`features/simulations` importa de `printers`, `materials`, `channels`, `settings` e `pricing`. Nenhuma delas importa `simulations`.

## 2. Banco

Uma migration, com as duas tabelas e a função.

### 2.1 Tabelas

As colunas de identidade, versão, datas e autoria e o trigger `track_record` seguem a constituição §5 (`…padrão`). No projeto, todo `check` recebe nome explícito.

```sql
create table public.simulations (
  …padrão,
  name text not null check (name = btrim(name) and char_length(name) between 1 and 150),
  description text check (description = btrim(description) and char_length(description) between 1 and 2000),
  notes text check (notes = btrim(notes) and char_length(notes) between 1 and 2000),
  status text not null check (status in ('under_review', 'approved')),

  -- Impressão
  printer_id uuid not null references public.printers (id) on delete restrict,
  printer_name text not null,
  pieces integer not null check (pieces between 1 and 999999),
  print_minutes integer not null check (print_minutes between 1 and 5999999),
  average_power_w numeric(8, 2) not null check (average_power_w > 0),
  energy_tariff numeric(12, 6) not null check (energy_tariff >= 0),
  printer_price numeric(12, 2) not null check (printer_price >= 0),
  printer_lifespan_hours integer not null check (printer_lifespan_hours between 1 and 999999),
  maintenance_cost_per_hour numeric not null check (maintenance_cost_per_hour >= 0),
  maintenance_source text not null check (maintenance_source in ('printer', 'general')),

  -- Trabalho e extras
  preparation_minutes integer not null check (preparation_minutes between 0 and 5999999),
  finishing_minutes integer not null check (finishing_minutes between 0 and 5999999),
  assembly_minutes integer not null check (assembly_minutes between 0 and 5999999),
  labor_cost_per_hour numeric(8, 2) check (labor_cost_per_hour >= 0),
  failure_rate_percent numeric(5, 2) not null
    check (failure_rate_percent >= 0 and failure_rate_percent < 100),
  packaging_per_piece numeric(8, 2) not null check (packaging_per_piece >= 0),
  extra_costs numeric(8, 2) not null check (extra_costs >= 0),
  extra_costs_description text
    check (extra_costs_description = btrim(extra_costs_description)
           and char_length(extra_costs_description) between 1 and 200),

  -- Canal e preço
  sales_channel_id uuid not null references public.sales_channels (id) on delete restrict,
  sales_channel_name text not null,
  commission_percent numeric(5, 2) not null check (commission_percent >= 0),
  tax_percent numeric(5, 2) not null check (tax_percent >= 0),
  fixed_fee numeric(8, 2) not null check (fixed_fee >= 0),
  fixed_fee_basis text check (fixed_fee_basis in ('per_unit', 'per_order')),
  units_per_order integer check (units_per_order between 1 and 999999),
  price_mode text not null check (price_mode in ('margin', 'markup')),
  margin_percent numeric(5, 2) check (margin_percent >= 0),
  markup_percent numeric(6, 2) check (markup_percent >= 0),

  adjusted_fields text[] not null default '{}' check (adjusted_fields <@ array[
    'average_power', 'packaging', 'failure_rate', 'commission', 'tax',
    'fixed_fee', 'fixed_fee_basis', 'margin']::text[]),
  rules_version smallint not null check (rules_version >= 1),

  -- Resultado: valores exatos do motor, sem arredondar
  material_cost numeric not null check (material_cost >= 0),
  energy_cost numeric not null check (energy_cost >= 0),
  depreciation_cost numeric not null check (depreciation_cost >= 0),
  maintenance_cost numeric not null check (maintenance_cost >= 0),
  failure_reserve_cost numeric not null check (failure_reserve_cost >= 0),
  labor_cost numeric not null check (labor_cost >= 0),
  packaging_cost numeric not null check (packaging_cost >= 0),
  extras_cost numeric not null check (extras_cost >= 0),
  total_cost numeric not null check (total_cost >= 0),
  unit_cost numeric not null check (unit_cost >= 0),
  total_weight_g numeric not null check (total_weight_g > 0),
  energy_kwh numeric not null check (energy_kwh >= 0),
  cost_per_gram numeric not null check (cost_per_gram >= 0),
  cost_per_hour numeric not null check (cost_per_hour >= 0),
  minimum_price numeric not null check (minimum_price >= 0),
  suggested_price numeric not null,
  unit_fees numeric not null check (unit_fees >= 0),
  unit_profit numeric not null,
  net_margin_percent numeric,

  constraint simulations_total_check check (abs(total_cost - (
    material_cost + energy_cost + depreciation_cost + maintenance_cost
    + failure_reserve_cost + labor_cost + packaging_cost + extras_cost)) < 0.000001),
  constraint simulations_unit_cost_check check (abs(unit_cost * pieces - total_cost) < 0.000001),
  constraint simulations_price_check check (suggested_price >= minimum_price),
  constraint simulations_percent_sum_check
    check (commission_percent + tax_percent + coalesce(margin_percent, 0) < 100),
  constraint simulations_fee_basis_check check (fixed_fee = 0 or fixed_fee_basis is not null),
  constraint simulations_units_check
    check ((fixed_fee_basis is not distinct from 'per_order') = (units_per_order is not null)),
  constraint simulations_mode_check
    check ((price_mode = 'margin') = (margin_percent is not null)
       and (price_mode = 'markup') = (markup_percent is not null)),
  constraint simulations_labor_check
    check (preparation_minutes + finishing_minutes + assembly_minutes = 0
        or labor_cost_per_hour is not null)
);
create index simulations_created_idx on public.simulations (created_at desc, id);
create index simulations_printer_idx on public.simulations (printer_id);
create index simulations_channel_idx on public.simulations (sales_channel_id);

create table public.simulation_materials (
  simulation_id uuid not null references public.simulations (id) on delete cascade,
  position smallint not null check (position >= 1),
  material_type_id uuid not null references public.material_types (id) on delete restrict,
  material_name text not null,
  filament_roll_id uuid references public.filament_rolls (id) on delete restrict,
  roll_label text,
  weight_g numeric(8, 2) not null check (weight_g >= 0),
  cost_per_kg numeric not null check (cost_per_kg >= 0),
  constraint simulation_materials_roll_check
    check ((filament_roll_id is null) = (roll_label is null)),
  primary key (simulation_id, position)
);
create index simulation_materials_type_idx on public.simulation_materials (material_type_id);
create index simulation_materials_roll_idx on public.simulation_materials (filament_roll_id);
```

- **Sem precisão fixa** nos resultados, no custo por kg e na manutenção: são quocientes, e arredondá-los faria o retrato divergir da tela.
- **Tolerância de 0,000001:** o motor limpa cada componente em 20 casas; a soma dos valores limpos pode diferir do total limpo na última casa.
- **Nomes copiados:** o detalhe não faz join com cadastro. As FKs só impedem a exclusão e servirão aos filtros da 009.
- **Só o percentual do modo usado é gravado.**

### 2.2 Função

```sql
create_simulation(p_simulation jsonb, p_materials jsonb) returns uuid
-- plpgsql, security invoker, set search_path = ''
```

1. `p_materials` que não seja lista com ao menos um item é recusado com `23514`.
2. Lê `p_simulation` com `jsonb_populate_record(null::public.simulations, …)` e insere com lista explícita de colunas. Identidade, versão, datas e autoria não entram na lista. Os decimais chegam como texto (D34).
3. Lê `p_materials` com `jsonb_to_recordset … with ordinality`; a posição é a ordem da lista.
4. Devolve só o `id` (D39).

Um parâmetro `jsonb` em vez de cerca de 50 nomeados: o tipo do lado do cliente vem de `TablesInsert<'simulations'>` no mapper, então coluna trocada falha no `typecheck`.

**Aprovar** altera uma linha e não precisa de função: `update({ status: 'approved' })` por `id` e `version`, com `.select('id')`.

### 2.3 Permissões

RLS ligada nas duas tabelas. Toda policy é `to authenticated` e usa `(select private.is_active_user())`; `update` leva `using` e `with check`.

| Objeto | `anon` | `authenticated` |
| --- | --- | --- |
| `simulations` | Nada | `select`, `insert`, `update` **só da coluna `status`** |
| `simulation_materials` | Nada | `select`, `insert` |
| `create_simulation` | Nada | `execute` |

- **Aprovar é só de ida:** a policy de `update` tem `with check (… and status = 'approved')`. A 009 a troca ao permitir voltar para Em análise.
- **Retrato protegido:** sem `grant` nas demais colunas, o banco recusa mudar um custo salvo com `42501`. O trigger `track_record` altera versão e autoria mesmo assim (P17).
- **Material só na criação:** a policy de `insert` de `simulation_materials` exige também que a simulação tenha `created_at = now()`. Dentro de uma transação, `now()` não muda; numa operação posterior, a condição falha.
- **Não coberto:** um usuário ativo que chame o banco sem a tela pode inserir uma simulação sem materiais ou com contas próprias. É aceito, pois todos os usuários são de confiança (D4) e o cálculo mora no `domain/`.

### 2.4 Obrigação das próximas specs

- **009:** acrescenta edição, exclusão e volta para Em análise, com os `grant` e as policies correspondentes. Mudança de fórmula aumenta `PRICING_RULES_VERSION`.
- **010:** referencia `simulations (id)` com `on delete set null`, para a exclusão da origem não afetar o produto.
- **014:** a importação precisa preservar `created_at`; soma-se à P12.

## 3. Domínio

```ts
// features/simulations/domain/entities.ts
/** `null` segue a sugestão; senão, o valor desta simulação (vazio ou inválido é `value: null`). */
type Adjustment<T> = { value: T | null } | null;

type SimulationDraft = {
  printerId: string | null; pieces: number | null; printMinutes: number | null;
  materials: { materialTypeId: string | null; rollId: string | null; weight: Decimal | null }[];
  averagePower: Adjustment<Decimal>;
  preparationMinutes: number | null; finishingMinutes: number | null; assemblyMinutes: number | null;
  failureRate: Adjustment<Decimal>; packaging: Adjustment<Decimal>; extraCosts: Decimal | null;
  channelId: string | null;
  commission: Adjustment<Decimal>; tax: Adjustment<Decimal>; fixedFee: Adjustment<Decimal>;
  fixedFeeBasis: Adjustment<FixedFeeBasis>; unitsPerOrder: number | null;
  priceMode: PriceMode; margin: Adjustment<Decimal>; markup: Decimal | null;
};

type SimulationSources = {
  printers: PrinterOption[]; materialTypes: MaterialTypeSummary[]; rolls: RollOption[];
  channels: ChannelSummary[]; settings: Settings;
};

type SourceIssue = { field: 'printer' | 'channel' | `materials.${number}.type` | `materials.${number}.roll`;
  reason: 'missing' | 'unavailable' };
type SimulationIssue = PricingIssue | SourceIssue;

type Calculation = {
  printer: PrinterOption | null; channel: ChannelSummary | null;
  suggestions: { averagePower; failureRate; packaging; commission; tax; fixedFee; fixedFeeBasis; margin };
  materials: { type: MaterialTypeSummary | null; roll: RollOption | null;
    costPerKg: Decimal | null; cost: Decimal | null }[];
  totalWeight: Decimal | null;                 // null se algum peso faltar
  maintenance: { costPerHour: Decimal; source: MaintenanceSource } | null;
  batch: BatchInput; terms: SaleTerms;         // os valores que valem
  cost: BatchCost | null; quote: PriceQuote | null;
  costIssues: SimulationIssue[]; priceIssues: SimulationIssue[];
};

simulate(draft: SimulationDraft, sources: SimulationSources): Calculation

type ChannelComparison = { channel: ChannelSummary; isSelected: boolean;
  unitCost: Decimal; quote: PriceQuote };
compareChannels(draft, sources): { rows: ChannelComparison[]; unconfigured: number }

type SimulationDetails = { name: string; description: string | null; notes: string | null;
  extraCostsDescription: string | null; status: SimulationStatus };
toSnapshot(details, draft, calculation): SimulationSnapshot | null   // null com pendência

interface SimulationRepository {
  list(params: { page: number }): Promise<Page<SimulationSummary>>;
  get(id: string): Promise<Simulation | null>;
  create(snapshot: SimulationSnapshot): Promise<string>;
  approve(target: Target): Promise<void>;
}
```

`SimulationStatus` é `'under_review' | 'approved'`. `SimulationSnapshot` tem os campos da §2.1 com `BatchCost` e `PriceQuote` do motor; `Simulation` é o retrato com `RecordInfo`. O detalhe exibe `BatchCost` sem recalcular; só a participação é derivada dos valores salvos, com `decimalMath`.

- **`simulate`** só escolhe valores e chama `suggestPower`, `resolveMaintenance`, `rollCostPerKg`, `calculateBatchCost` e `quotePrice`. Nenhuma fórmula é refeita (D50).
- **Potência sugerida:** entram as linhas com tipo escolhido; peso vazio conta como zero só para esta escolha.
- **Custo por kg do rolo:** com 40 casas, como as divisões do motor (D51). Com 10, o CA-008-18 daria 99,9999999….
- **Peso inválido ou vazio:** a linha gera pendência no peso, sem uma segunda sobre o total.
- **Comparação:** a embalagem muda o custo, então cada canal passa por `calculateBatchCost`. Ordem: selecionado primeiro, depois por nome. Só aparece com custo válido em cada linha.
- **Sem canal escolhido,** a embalagem sugerida é nula, e o custo fica pendente só por falta do canal, sem uma segunda pendência de embalagem.

## 4. Dados

**Consultas para escolha**, uma por feature dona, sem paginação e só com não arquivados:

| Método novo | Devolve |
| --- | --- |
| `PrinterRepository.listActive()` | `PrinterOption`: nome, padrão, valor, vida útil, potência padrão, manutenção e potências por tipo |
| `MaterialTypeRepository.listWithCosts()` | `MaterialTypeSummary[]` |
| `RollRepository.listActive()` | `RollOption`: identificação, `materialTypeId`, data e os três valores do custo; mais recentes primeiro |
| `ChannelRepository.listActive()` | `ChannelSummary[]` |

- `listOptions` dos tipos não muda; Impressoras continua a usá-lo.
- Lista de simulações: `.range()`, `count: 'exact'`, `created_at` decrescente e desempate por `id`, com `fetchPage`.
- Detalhe: todas as colunas, decimais com `::text`, `creator`, `editor` e materiais ordenados por posição.
- `toSnapshotRow` monta os dois parâmetros da função, com decimais em texto.

| Situação | Código | Tratamento |
| --- | --- | --- |
| Item excluído ao salvar | `23503` → `MISSING_REFERENCE` | Mensagem no topo e nova consulta das fontes |
| Aprovar com versão antiga | Zero linhas → `CONFLICT` | `ActionFailure` com "Recarregar" |
| Inexistente | Zero linhas → `NOT_FOUND` | Padrão da 003 |
| Excluir cadastro em uso | `23503` → `IN_USE` | Já tratado nas specs 004 a 006 |

## 5. TanStack Query

| Consulta | Chave | `staleTime` |
| --- | --- | --- |
| Lista | `['simulations', 'list', params]` | 30 s, com `keepPreviousData` |
| Detalhe | `['simulations', 'detail', id]` | 0 |
| Impressoras, tipos, rolos e canais ativos | sob a chave raiz de cada feature | 0 |
| Parâmetros | `['settings']` (já existe) | 0 |

- **`useSimulationSources`** reúne as cinco consultas com `refetchOnMount: 'always'`. O formulário abre só depois da primeira leitura completa, para a impressora e o canal iniciais serem os padrões atuais.
- **Volta da outra aba:** `refetchOnWindowFocus`, já ativo por padrão, relê as fontes. A sessão é compartilhada entre abas.
- **Falha ao reler** mantém os dados anteriores e o formulário utilizável.
- **Gravar** invalida `['simulations', 'list']`; **aprovar** invalida `['simulations']`. Sem cache otimista (D35).

## 6. Rotas e telas

As três rotas ficam sob `ProtectedLayout`, em lazy loading, com a mesma proteção no banco por `is_active_user()`. `/simulations` entra em `BUILT`. `new` vence `:id`, que é validado como UUID.

**Formulário**

- Usa `useRecordForm`, `UnsavedChangesGuard` e `FormFailure`. `ConflictDialog` não se aplica a registro novo.
- **Campo ajustável:** o formulário guarda `string | null`. `null` exibe a sugestão atual; digitar guarda o texto; "Voltar ao sugerido" grava `null`. Assim, a sugestão muda sem marcar o formulário como alterado. Ao perder o foco, `DecimalInput` normaliza o texto: se só a sugestão estava exibida, isso não pode virar ajuste.
- **Leitura ao digitar:** `useWatch` e uma leitura campo a campo com os mesmos validadores do schema. Campo inválido chega ao domínio como `null`, e a mensagem do validador substitui a do motor para aquele campo.
- **Schema Zod:** valida textos, limites e o nome. A situação vem do botão usado.
- **Gravar o que está na tela (RN-008-06):** o clique fixa o retrato do cálculo exibido, e é esse objeto que `save` envia. Resposta de consulta que chegue depois não o altera.
- **Salvar com pendência:** `toSnapshot` devolve `null`; nada é enviado, e o foco vai à lista.
- **Troca de canal:** uma só função, usada pelo campo e pela comparação, grava `null` em comissão, imposto, taxa fixa, forma e margem. O aviso é `role="status"` e só aparece se algo foi descartado.
- **Seções:** `<details>` nativo, com os campos sempre montados. Levar o foco a um campo abre antes a seção.
- **Atalhos:** `Link` com `target="_blank"` e indicação "(abre em nova aba)" no nome acessível.
- **`issueText.ts`** traduz cada pendência em seção, texto, campo e atalho. Mensagem não prevista cai em um texto genérico com o nome do campo.

**Resultado**

- `result/` recebe `BatchCost` e `PriceQuote`; serve ao formulário e ao detalhe.
- **Gráfico:** SVG próprio, com a largura das barras em atributos, sem `style` nem biblioteca. Não depende de afrouxar a CSP (D36). Ordem fixa, igual à da tabela.
- **Teste de preço:** `evaluatePrice` com as taxas que valem. É estado local, fora do formulário: não conta como alteração.
- **Anúncio:** uma região `aria-live="polite"` separada, atualizada 1 s depois da última alteração.
- **Resumo fixo do celular:** `scroll-padding-bottom` igual à altura dele. Com pendência, mostra "Faltam 3 dados" no lugar dos valores.
- **Comparação:** tabela no desktop e cartões no celular, com o botão "Usar Shopee". O selecionado leva "Selecionado".

**Detalhe:** `DetailSection` por grupo e "Aprovar" com a versão exibida, em `SimulationActions`.

## 7. Tratamento de erro

Erro de consulta fica na própria tela, com "Tentar novamente". Erro de gravação fica no campo ou no topo, e o formulário continua preenchido. Falha inesperada de renderização cai no `errorElement` da rota. Nenhuma mensagem do banco é exibida.

## 8. Testes

| Tipo | Cobertura |
| --- | --- |
| Unitário | `simulate` (sugestões, ajustes, cada pendência, manutenção, exemplo da 007, CA-008-18), `compareChannels`, `toSnapshot`, schema e limites, textos das pendências, mappers com decimal além da precisão de `number` |
| Integração (MSW) | Quatro estados da lista e do detalhe; formulário, ajuste e volta ao sugerido, troca de canal, pendências, teste de preço, comparação, salvar nas duas situações, item excluído, falha de rede; aprovar e conflito |
| Banco (pgTAP) | Cada operação permitida e negada (`anon` e conta desativada); constraints; função completa e desfazer em erro; coluna de custo recusada; volta para Em análise recusada; material em simulação antiga recusado; exclusão recusada dos quatro cadastros |
| E2E (Playwright) | Exemplo da 007 só por teclado até o detalhe; atalho em nova aba e volta; 360 px; falta de rede |
| Docker, com Supabase local | Valores exatos no banco e após atualizar; mudar cadastros sem alterar o retrato; aprovação concorrente; CSP sem violação |

- **Material em simulação antiga no pgTAP:** o teste roda em uma só transação, em que `now()` não muda. Ele precisa criar a simulação com `created_at` no passado, com o trigger desligado pelo superusuário.
- **`fakeSupabase.ts`:** passa a atender simulações, antes das impressoras, que respondem a qualquer outra `rpc`. O servidor simulado recusa excluir cadastro em uso.
- **`routes.test.tsx`:** `/simulations` sai dos casos "em construção".
- **Limpeza do teste Docker:** simulações não podem ser excluídas pela tela; o teste as remove como superusuário antes dos cadastros que usou e devolve parâmetros e canais ao estado original.

## 9. Decisões e verificações

A T001 registra em `architecture.md`.

| ID | Decisão | Motivo |
| --- | --- | --- |
| D53 | Retrato em colunas, com nomes copiados e valores exatos; as FKs só impedem a exclusão. | Lista, filtros e produtos leem direto, e mudar um cadastro não altera o histórico. |
| D54 | O banco não refaz o cálculo; confere limites e se os componentes somam o total. | A fórmula tem um só lugar (D50). |
| D55 | Simulação salva só aceita mudança de situação, por `grant` de coluna, até a 009. | A imutabilidade não depende da tela. |
| D56 | Valor sugerido não entra no formulário; só o ajuste é guardado. | A sugestão acompanha o cadastro sem apagar o digitado. |
| D57 | Cada retrato leva `PRICING_RULES_VERSION`. | Uma fórmula nova não reinterpreta simulações antigas. |
| D58 | Gráfico de custos em SVG próprio. | Uma barra por componente não justifica dependência nem risco com a CSP. |

| ID | Verificar | Se falhar |
| --- | --- | --- |
| P17 | Com `grant update (status)`, o trigger `track_record` ainda altera versão e autoria, e o `update` com `.select('id')` funciona pelo PostgREST. | Função `approve_simulation`, `security definer`, com checagem de usuário ativo |

## 10. Riscos

- **Tela grande:** é o maior formulário do sistema. O cálculo e as pendências ficam no `domain/`, testados sem tela.
- **Preço muda ao voltar à aba:** outra pessoa pode ter alterado um cadastro. É o comportamento da RN-008-06; o que é salvo é o que está visível.
- **Mais de 1.000 rolos ativos:** o PostgREST limita a resposta, e os mais antigos sumiriam da escolha. Arquivar rolos acabados evita o caso; não há aviso.
- **Falha de rede depois do envio:** a simulação pode ter sido gravada sem a tela saber, e salvar de novo cria outra. Igual aos demais cadastros.
- **Instalação existente:** a imagem nova exige `db migrate`. Sem ela, Simulações mostra erro. O README avisa.
- **Projeto hospedado:** as migrations da 003 à 006 ainda não foram conferidas nele. A desta spec entra na mesma conferência manual.

## 11. Referências

- [Privilégios por coluna no PostgreSQL](https://www.postgresql.org/docs/17/sql-grant.html)
- [Funções JSON no PostgreSQL](https://www.postgresql.org/docs/17/functions-json.html)
- [`style-src` na CSP](https://developer.mozilla.org/docs/Web/HTTP/Headers/Content-Security-Policy/style-src)
