# Plano técnico — 006

O SQL e as assinaturas abaixo são projeto, não código aplicado.

## 1. Estrutura

```text
src/
├── app/router.tsx                         # altera: nove rotas de /settings
├── features/settings/
│   ├── domain/
│   │   ├── entities.ts                    # Settings e as entradas por categoria
│   │   ├── SettingsRepository.ts
│   │   └── settingsRules.ts               # manutenção, pendências e data sugerida
│   ├── data/{settingsMapper,settingsDatasource,settingsRepository}.ts
│   └── presentation/
│       ├── settingsKeys.ts, useSettings.ts
│       ├── SettingsPage.tsx, PendingList.tsx
│       └── energy/, maintenance/, labor/, production/   # página, formulário e schema
├── features/channels/
│   ├── domain/
│   │   ├── entities.ts, ChannelRepository.ts
│   │   └── channelRules.ts                # soma dos percentuais e limite
│   ├── data/{channelMapper,channelDatasource,channelRepository}.ts
│   └── presentation/
│       ├── channelKeys.ts, useChannels.ts, schema.ts, channelColumns.tsx
│       ├── ChannelListPage.tsx, ChannelDetailPage.tsx, NewChannelPage.tsx, EditChannelPage.tsx
│       └── ChannelForm.tsx, ChannelActions.tsx, PercentSum.tsx
├── features/materials/                    # altera: usa SectionNav e fetchPage de fora
├── infrastructure/supabase/page.ts        # recebe materials/data/page.ts
├── shared/
│   ├── lib/format.ts                      # altera: formatTariff
│   └── ui/section-nav.tsx                 # cria, a partir de MaterialsNav
└── testing/settings/                      # cria: servidor simulado, fora da imagem
supabase/
├── migrations/<timestamp>_create_app_settings.sql
├── migrations/<timestamp>_create_sales_channels.sql
└── tests/09_app_settings.test.sql, 10_sales_channels.test.sql
tests/
├── e2e/settings.spec.ts
└── docker/{settings,dbMigrate}.test.ts    # cria o primeiro; altera o segundo
```

`features/settings` importa de `features/channels` só o hook do canal padrão e a navegação para ele. `channels` não importa `settings`: a 011 usará canais sem depender dos parâmetros.

## 2. Banco

Duas migrations, nesta ordem, com os dados iniciais na migration de cada tabela (D18). As colunas de identidade, versão, datas e autoria e o trigger `track_record` seguem a constituição §5 (`…padrão`). No projeto, todo `check` recebe nome explícito.

### 2.1 `create_app_settings`

```sql
create table public.app_settings (
  …padrão,
  energy_tariff numeric(12, 6) check (energy_tariff >= 0),
  energy_tariff_updated_on date check (
    energy_tariff_updated_on between date '2000-01-01'
      and (now() at time zone 'America/Sao_Paulo')::date
  ),
  energy_notes text check (energy_notes = btrim(energy_notes) and char_length(energy_notes) between 1 and 2000),
  maintenance_mode text not null default 'direct' check (maintenance_mode in ('direct', 'budget')),
  maintenance_cost_per_hour numeric(10, 4) check (maintenance_cost_per_hour >= 0),
  maintenance_monthly_budget numeric(12, 2) check (maintenance_monthly_budget >= 0),
  maintenance_monthly_hours integer check (maintenance_monthly_hours between 1 and 999999),
  labor_cost_per_hour numeric(8, 2) check (labor_cost_per_hour >= 0),
  failure_rate_percent numeric(5, 2) not null default 0
    check (failure_rate_percent >= 0 and failure_rate_percent < 100),
  constraint app_settings_tariff_date_check
    check ((energy_tariff is null) = (energy_tariff_updated_on is null)),
  constraint app_settings_maintenance_budget_check
    check ((maintenance_monthly_budget is null) = (maintenance_monthly_hours is null))
);
create unique index app_settings_single_row_key on public.app_settings ((true));

insert into public.app_settings default values;
```

- **Registro único:** o índice sobre uma constante recusa a segunda linha, e `authenticated` não recebe `insert` nem `delete`.
- **Data com `now()` no `check`:** mesma forma já verificada na 005 (P15).
- **Percentuais** são guardados como o usuário digita: `5.00` é 5%.

### 2.2 `create_sales_channels`

```sql
create table public.sales_channels (
  …padrão,
  name text not null check (name = btrim(name) and char_length(name) between 1 and 100),
  commission_percent numeric(5, 2) check (commission_percent >= 0 and commission_percent < 100),
  tax_percent numeric(5, 2) check (tax_percent >= 0 and tax_percent < 100),
  fixed_fee numeric(8, 2) check (fixed_fee >= 0),
  fixed_fee_basis text check (fixed_fee_basis in ('per_unit', 'per_order')),
  target_margin_percent numeric(5, 2)
    check (target_margin_percent >= 0 and target_margin_percent < 100),
  packaging_cost numeric(8, 2) check (packaging_cost >= 0),
  notes text check (notes = btrim(notes) and char_length(notes) between 1 and 2000),
  is_default boolean not null default false,
  is_archived boolean not null default false,
  is_configured boolean not null generated always as (
    commission_percent is not null and tax_percent is not null and fixed_fee is not null
    and target_margin_percent is not null and packaging_cost is not null
  ) stored,
  constraint sales_channels_percent_sum_check
    check (commission_percent + tax_percent + target_margin_percent < 100),
  constraint sales_channels_fee_basis_check check (fixed_fee = 0 or fixed_fee_basis is not null),
  constraint sales_channels_default_not_archived_check check (not (is_default and is_archived))
);
create unique index sales_channels_active_name_key
  on public.sales_channels (lower(name)) where not is_archived;
create unique index sales_channels_single_default_key
  on public.sales_channels (is_default) where is_default;

insert into public.sales_channels (name, is_default) values
  ('Venda direta', true), ('WhatsApp', false), ('Shopee', false),
  ('Mercado Livre', false), ('Outros', false);
```

- **`is_configured` é gerada:** a tela só salva com os cinco valores, então salvar equivale a configurar (RN-006-04). Quem gravar pela API sem algum deles continua "Não configurado", que é o lado seguro.
- **Canais iniciais:** com valores nulos, as comparações não reprovam, e a linha é aceita.

**Função `set_default_sales_channel(p_id uuid, p_version integer) returns uuid`**, `security invoker`, `search_path` vazio e igual em forma a `set_default_printer`:

1. Pega um `pg_advisory_xact_lock` próprio, diferente do das impressoras.
2. Lê com `for update`. Não achou: `CF002`. Versão diferente: `CF001`. Já é o padrão: não altera nada.
3. Desmarca o atual e depois marca o novo. Arquivado é recusado pelo `check`.

O canal que perde a marca muda de versão; quem o estiver editando recebe o aviso de conflito, como na 004.

**Sem função:** criar, editar, arquivar (`is_archived: true, is_default: false`), reativar e excluir alteram uma só linha.

### 2.3 Permissões

RLS ligada. Toda policy é `to authenticated` e usa `(select private.is_active_user())`; `update` leva `using` e `with check`.

| Objeto | `anon` | `authenticated` |
| --- | --- | --- |
| `app_settings` | Nada | `select`, `update` |
| `sales_channels` | Nada | `select`, `insert`, `update`, `delete` |
| `set_default_sales_channel` | Nada | `execute` |

### 2.4 Obrigação das próximas specs

A 008 e a 011 devem referenciar `sales_channels (id)` com `on delete restrict` e índice, sem depender dela para exibir valores: simulação e venda guardam retrato, inclusive dos parâmetros gerais.

## 3. Domínio

```ts
// features/settings/domain/entities.ts
type MaintenanceMode = 'direct' | 'budget';
type EnergyInput = { tariff: Decimal | null; updatedOn: string | null; notes: string | null };
type MaintenanceInput = {
  mode: MaintenanceMode; costPerHour: Decimal | null;
  monthlyBudget: Decimal | null; monthlyHours: number | null;
};
type LaborInput = { costPerHour: Decimal | null };
type ProductionInput = { failureRate: Decimal };
type Settings = RecordInfo & {
  energy: EnergyInput; maintenance: MaintenanceInput;
  labor: LaborInput; production: ProductionInput;
};

// features/settings/domain/settingsRules.ts
budgetPerHour(budget: Decimal | null, hours: number | null): Decimal | null   // 10 casas
generalMaintenance(maintenance: MaintenanceInput): Decimal | null
type MaintenanceSource = 'printer' | 'general';
resolveMaintenance(printerCost: Decimal | null, maintenance: MaintenanceInput):
  { costPerHour: Decimal; source: MaintenanceSource } | null
type PendingItem = 'tariff' | 'maintenance' | 'labor' | 'defaultChannel';
pendingItems(
  settings: Pick<Settings, 'energy' | 'maintenance' | 'labor'>,
  defaultChannel: { isConfigured: boolean } | null,
): PendingItem[]
suggestTariffDate(
  current: Decimal | null | 'invalid',
  saved: Pick<EnergyInput, 'tariff' | 'updatedOn'>,
  today: string,
): string | null

interface SettingsRepository {
  get(): Promise<Settings>;
  saveEnergy(target: Target, input: EnergyInput): Promise<void>;
  saveMaintenance(target: Target, input: MaintenanceInput): Promise<void>;
  saveLabor(target: Target, input: LaborInput): Promise<void>;
  saveProduction(target: Target, input: ProductionInput): Promise<void>;
}

// features/channels/domain/entities.ts
type FixedFeeBasis = 'per_unit' | 'per_order';
type ChannelSummary = {
  id: string; name: string;
  commission: Decimal | null; tax: Decimal | null; fixedFee: Decimal | null;
  fixedFeeBasis: FixedFeeBasis | null; targetMargin: Decimal | null; packagingCost: Decimal | null;
  isConfigured: boolean; isDefault: boolean; isArchived: boolean;
};
type Channel = ChannelSummary & RecordInfo & { notes: string | null };
type ChannelInput = {
  name: string; commission: Decimal; tax: Decimal; fixedFee: Decimal;
  fixedFeeBasis: FixedFeeBasis | null; targetMargin: Decimal; packagingCost: Decimal;
  notes: string | null;
};

// features/channels/domain/channelRules.ts
percentSum(values: readonly (Decimal | null)[]): Decimal
isPercentSumValid(commission: Decimal, tax: Decimal, margin: Decimal): boolean

interface ChannelRepository {
  list(params: ChannelListParams): Promise<Page<ChannelSummary>>;
  get(id: string): Promise<Channel | null>;
  getDefault(): Promise<ChannelSummary | null>;
  create(input: ChannelInput): Promise<string>;
  update(target: Target, input: ChannelInput): Promise<string>;
  setDefault(target: Target): Promise<void>;
  archive(target: Target): Promise<void>;
  reactivate(target: Target): Promise<void>;
  remove(id: string): Promise<void>;
}
```

- `Target` é `{ id: string; version: number }`.
- `resolveMaintenance` recebe o valor da impressora, não a impressora. A 008 a chama antes do motor; a 007 continua sem conhecer cadastros.
- Zero é valor em todas as regras; só `null` é ausência.

## 4. Dados

- **Parâmetros:** uma linha, decimais com `::text`, `creator` e `editor`. Cada `save…` atualiza só as colunas da categoria, por `id` e `version`, com `.select('id')`. A tela relê o registro.
- **Linha ausente:** a RLS devolve vazio para conta desativada. O repositório lança `NOT_FOUND`, tratado como na 003.
- **Canais:** `.range()`, `count: 'exact'`, busca por `ilike` em `name` com `escapeSearch`, ordenação por `name` e desempate por `id`.
- **`fetchPage` e `failure`** saem de `features/materials/data/page.ts` para `infrastructure/supabase/page.ts`, sem mudar. `channels` não pode importar o `data/` de `materials`.

| Situação | Código | Tratamento |
| --- | --- | --- |
| Nome repetido ao salvar | `23505` → `DUPLICATE` | Erro no campo Nome |
| Nome repetido ao reativar | `23505` → `DUPLICATE` | Mensagem própria da spec §7 |
| Excluir em uso | `23503` → `IN_USE` | Mensagem própria e "Arquivar" |
| Versão antiga | `CF001` ou zero linhas → `CONFLICT` | `ConflictDialog` ou "Recarregar" |
| Inexistente | `CF002` ou zero linhas → `NOT_FOUND` | Padrão da 003 |

## 5. TanStack Query

| Consulta | Chave | `staleTime` |
| --- | --- | --- |
| Parâmetros | `['settings']` | 0 |
| Lista de canais | `['sales-channels', 'list', params]` | 30 s, com `keepPreviousData` |
| Detalhe do canal | `['sales-channels', 'detail', id]` | 0 |
| Canal padrão | `['sales-channels', 'default']` | 0 |

- **Gravar parâmetros:** invalida `['settings']`.
- **Gravar canal:** invalida `['sales-channels']`, pois trocar o padrão muda dois canais. Excluir também remove o detalhe do cache.
- **Edição:** `refetchOnMount: 'always'`, esperando a leitura, como na 004. Sem cache otimista (D35).

## 6. Rotas e telas

As nove rotas da spec §7 ficam sob `ProtectedLayout`, em lazy loading, com a mesma proteção no banco por `is_active_user()`. `/settings` só sai das áreas em construção quando o resumo existir. A rota fixa `new` vence `:id`, que é validado como UUID.

**Um formulário por rota:** o React Router só mantém um bloqueio de navegação por vez, e `UnsavedChangesGuard` depende dele. Quatro formulários na mesma página deixariam alterações sem aviso, e salvar um mudaria a versão usada pelos outros.

**Resumo**

- `SettingsPage` mostra os valores com `DetailSection` e um link "Editar" por seção, com nome acessível próprio ("Editar energia").
- `PendingList` recebe os itens de `pendingItems`. A consulta do canal padrão é separada: se falhar, só o item dela mostra erro.
- O atalho navega com `state: { focus: '<campo>' }`; o formulário foca esse campo ao abrir. Sem `state`, o foco segue o padrão atual.
- `SectionNav` generaliza `MaterialsNav`: rótulo e lista de links, com `aria-current`. Os textos de Materiais não mudam.

**Formulários de categoria:** usam `useRecordForm`, `UnsavedChangesGuard`, `ConflictDialog` e `FormFailure`.

- **Energia:** ao mudar o valor, `suggestTariffDate` define a data, desde que o usuário não a tenha editado. O `DateInput` só lê o valor na abertura (P16), então aplicar a sugestão exige `setValue` **e** trocar a `key` do campo para remontá-lo. A remontagem ocorre só quando a sugestão muda e com o foco no campo do valor.
- **Manutenção:** botões de opção nativos em `fieldset`, sem dependência nova. Os campos dos dois modos ficam sempre habilitados e são sempre validados, para que nenhum erro fique escondido. A seção do modo escolhido leva "Em uso". O valor calculado fica em `aria-live="polite"`.
- **Mão de obra e Produção:** um campo cada, com `MoneyInput` e `PercentInput`.

**Formulário do canal**

- Percentuais com `PercentInput` e `decimalField({ required: true, max: '99.99' })`; valores com `MoneyInput`. `DUPLICATE` vai para `name`.
- `superRefine` confere a soma (erro em `targetMargin`) e a forma da taxa (erro em `fixedFeeBasis`).
- `PercentSum` observa os três campos, em `aria-live="polite"`.
- A forma escolhida é gravada mesmo com taxa zero.

**Detalhe e ações:** `ChannelActions` segue `PrinterActions`, com `ActionFailure` e `ConfirmDialog`. As duas não são unificadas: diferem em textos, gênero e consequências.

## 7. Tratamento de erro

Erro de consulta fica na própria tela, com "Tentar novamente". Erro de gravação fica no campo, no diálogo ou no topo. Falha inesperada de renderização cai no `errorElement` da rota. Nenhuma mensagem do banco é exibida.

## 8. Testes

| Tipo | Cobertura |
| --- | --- |
| Unitário | Regras das duas features (zero contra vazio, CA-006-02, CA-006-04, CA-006-06), data sugerida, schemas, mappers com decimal além da precisão de `number`, `formatTariff` |
| Integração (MSW) | Resumo e pendências; os quatro formulários; quatro estados da lista, busca e filtro; formulário, soma ao digitar, conflito, padrão, arquivar, reativar, excluir e excluir em uso |
| Banco (pgTAP) | Cada operação com acesso permitido e negado (`anon` e conta desativada); segunda linha de parâmetros recusada; constraints; dados iniciais; função do padrão com `CF001`, `CF002` e desfazer completo; canal em uso por tabela de teste |
| E2E (Playwright) | Configurar pelo atalho e cadastrar canal só por teclado; data sugerida no navegador real; falta de rede; 360 px |
| Docker, com Supabase local | Dois usuários em conflito e vendo os mesmos valores, decimais exatos no banco, CSP sem violação |

- **Regra dupla de "configurado":** a mesma tabela de casos prova `is_configured` no pgTAP e o servidor simulado dos testes.
- **Atualização repetida (CA-006-13):** `dbMigrate.test.ts` exclui um canal, edita outro e os parâmetros, e aplica as migrations de novo.
- **`routes.test.tsx`:** `/settings` sai dos casos "em construção"; os demais ficam.
- **`fakeSupabase.ts`:** passa a responder a parâmetros e canais, pois `navigation.spec.ts` abre a área.
- **Limpeza do teste Docker:** remove os canais criados e devolve parâmetros, canais iniciais e padrão ao estado original.

## 9. Decisões

A T001 registra em `architecture.md`.

| ID | Decisão | Motivo |
| --- | --- | --- |
| D45 | O modo de preço inicial das simulações é margem, usando a margem do canal. | A margem já é cadastrada; markup exigiria outro valor inicial. |
| D46 | Parâmetros gerais em uma única linha, criada por migration, sem `insert` nem `delete` para usuários. | A 008 lê tudo de uma vez; o custo é um conflito raro entre categorias. |
| D47 | `features/channels` é separada de `features/settings`, que a consome em um só sentido. | Simulações e vendas usam canais sem depender dos parâmetros. |
| D48 | "Configurado" é coluna gerada pela presença dos cinco valores. | Não há marca que possa divergir dos dados. |
| D49 | Um formulário por rota. | O roteador só mantém um bloqueio de saída por vez. |

## 10. Riscos

- **Materiais muda internamente:** a T001 move `fetchPage` e `MaterialsNav`. Termina com todos os testes da 005 passando, sem alterar verificações.
- **Data sugerida:** remontar o campo é o ponto mais frágil. É provado no Playwright, porque o jsdom não reproduz o campo nativo.
- **Relógio do computador adiantado:** a data sugerida pode ser recusada pelo banco, com erro genérico. Nada é gravado, e o usuário pode corrigir a data.
- **Instalação existente:** a imagem nova exige `db migrate`. Sem ela, Configurações mostra erro. O README avisa.
- **Projeto hospedado:** as migrations da 003 à 005 ainda não foram conferidas nele. As desta spec entram na mesma conferência manual.
- **Backup (014):** a importação deverá atualizar a linha única de parâmetros, não inserir outra, e ignorar `is_configured`. Soma-se à P12.
