# Plano técnico — 004

O SQL e as assinaturas abaixo são projeto, não código aplicado.

## 1. Estrutura

```text
src/
├── app/router.tsx                     # altera: rotas de /printers
├── core/
│   ├── decimal.ts                     # altera: mensagem de número inteiro
│   └── decimalMath.ts                 # cria: comparar, somar e dividir Decimal
├── features/printers/
│   ├── domain/
│   │   ├── entities.ts                # Printer, PrinterSummary, PrinterInput, MaterialType
│   │   ├── PrinterRepository.ts       # interface
│   │   └── printerRules.ts            # completude, depreciação, potência máxima e sugerida
│   ├── data/
│   │   ├── printerMapper.ts           # linha <-> entidade
│   │   ├── printerDatasource.ts       # consultas e rpc
│   │   └── printerRepository.ts       # implementação e tradução de erros
│   └── presentation/
│       ├── printerKeys.ts, usePrinters.ts, schema.ts
│       ├── PrinterListPage.tsx, PrinterDetailPage.tsx
│       ├── NewPrinterPage.tsx, EditPrinterPage.tsx
│       └── PrinterForm.tsx, PrinterActions.tsx, DepreciationPreview.tsx
├── shared/
│   ├── lib/{fieldSchemas,format}.ts   # altera: limites; potência, horas e custo por hora
│   └── ui/{data-table,not-found,power-input}.tsx
└── testing/printers/fakeServer.ts     # cria: servidor simulado, fora da imagem
supabase/
├── migrations/<timestamp>_create_material_types.sql
├── migrations/<timestamp>_create_printers.sql
└── tests/06_material_types.test.sql, 07_printers.test.sql
tests/
├── e2e/printers.spec.ts
└── docker/printers.test.ts            # imagem e Supabase local reais
```

- `NotFoundPage` passa de `src/app/` para `src/shared/ui/not-found.tsx`, porque uma feature não importa de `app/`. O cadastro de exemplo e o roteador passam a importar dali.
- `DataTable` ganha `emptyTitle` opcional; o padrão continua "Nenhum registro ainda".

## 2. Banco

Duas migrations, nesta ordem. Os dados iniciais ficam na mesma migration da tabela (D18). As colunas de identidade, versão, datas e autoria e o trigger `track_record` seguem a constituição §5 e aparecem abaixo como `…padrão`.

### 2.1 `create_material_types`

```sql
create table public.material_types (
  …padrão,
  name text not null
    constraint material_types_name_check
    check (name = btrim(name) and char_length(name) between 1 and 100)
);
create unique index material_types_name_key on public.material_types (lower(name));

insert into public.material_types (name) values ('PLA'), ('PETG'), ('ABS'), ('TPU');
```

Só leitura. A 005 acrescenta colunas, `grant` e policies de escrita.

### 2.2 `create_printers`

```sql
create table public.printers (
  …padrão,
  name text not null check (name = btrim(name) and char_length(name) between 1 and 100),
  manufacturer text check (manufacturer = btrim(manufacturer) and char_length(manufacturer) between 1 and 100),
  model text check (model = btrim(model) and char_length(model) between 1 and 100),
  purchase_price numeric(12, 2) check (purchase_price >= 0),
  lifespan_hours integer check (lifespan_hours between 1 and 999999),
  default_power_w numeric(8, 2) check (default_power_w > 0),
  max_power_w numeric(8, 2) check (max_power_w > 0),
  standby_power_w numeric(8, 2) check (standby_power_w >= 0),
  maintenance_cost_per_hour numeric(10, 4) check (maintenance_cost_per_hour >= 0),
  notes text check (notes = btrim(notes) and char_length(notes) between 1 and 2000),
  is_default boolean not null default false,
  is_archived boolean not null default false,
  has_estimated_power boolean not null default false,
  is_complete boolean not null generated always as (
    purchase_price is not null and lifespan_hours is not null and default_power_w is not null
  ) stored,
  search_text text not null generated always as (
    name || ' ' || coalesce(manufacturer, '') || ' ' || coalesce(model, '')
  ) stored,
  constraint printers_max_power_check check (max_power_w >= default_power_w),
  constraint printers_default_not_archived_check check (not (is_default and is_archived))
);
create unique index printers_active_name_key on public.printers (lower(name)) where not is_archived;
create unique index printers_single_default_key on public.printers (is_default) where is_default;

create table public.printer_material_powers (
  printer_id uuid not null references public.printers (id) on delete cascade,
  material_type_id uuid not null references public.material_types (id) on delete restrict,
  power_w numeric(8, 2) not null check (power_w > 0),
  primary key (printer_id, material_type_id)
);
create index printer_material_powers_type_idx on public.printer_material_powers (material_type_id);
```

- No projeto, todo `check` recebe nome explícito. Comparação com nulo não reprova, como desejado nos campos opcionais.
- `is_complete` existe para o filtro no servidor. A regra também está no `domain/`, e um teste mantém as duas iguais (§8).
- `search_text` evita montar um `or` do PostgREST com texto digitado, que exigiria escapar vírgula, aspas e parênteses. Também permite buscar "bambu lab a1".
- `on delete restrict` no tipo já garante a regra da 005: tipo em uso não é excluído.
- A tabela filha não tem versão nem autoria próprias: valem as da impressora.

**Potência máxima contra as potências por tipo:** a regra cruza duas tabelas. `private.check_printer_powers()`, `security invoker` e `search_path` vazio, roda `after insert or update` em `printer_material_powers` e `after update of max_power_w` em `printers`, e recusa com `23514`. O formulário já impede o caso; o trigger é a garantia.

### 2.3 Funções

Todas `security invoker`, `set search_path = ''`, com `execute` só para `authenticated`.

```sql
create_printer(p_name text, p_manufacturer text default null, p_model text default null,
  p_purchase_price numeric default null, p_lifespan_hours integer default null,
  p_default_power_w numeric default null, p_max_power_w numeric default null,
  p_standby_power_w numeric default null, p_maintenance_cost_per_hour numeric default null,
  p_notes text default null, p_material_powers jsonb default '[]') returns uuid

update_printer(p_id uuid, p_version integer, …os mesmos campos) returns uuid

set_default_printer(p_id uuid, p_version integer) returns uuid
```

`p_material_powers` é `[{"material_type_id": "…", "power_w": "75.00"}]`, lido por `jsonb_to_recordset`. O decimal vai como texto. Parâmetro omitido na alteração significa campo vazio, não "manter".

**`update_printer`**

1. Lê a impressora com `for update`. Não achou: `CF002`. Versão diferente: `CF001`.
2. Compara as potências (padrão, máxima, standby e por tipo) com as atuais. Se alguma mudou, `has_estimated_power` passa a `false`; senão, fica como está.
3. Apaga as potências por tipo, altera a impressora e insere as novas. Nessa ordem, o trigger da potência máxima não reprova um estado intermediário.

**`set_default_printer`**

1. Pega `pg_advisory_xact_lock` próprio, para que duas trocas simultâneas não esbarrem no índice único.
2. Lê com `for update` e confere a versão, como acima. Já é a padrão: não altera nada.
3. Desmarca a atual e depois marca a nova. Arquivada é recusada pelo `check`.

Trocar a padrão aumenta a versão da impressora que perdeu a marca. Quem a estiver editando recebe o aviso de conflito e recarrega; é aceito, por ser raro e não perder dados em silêncio.

**Sem função:** arquivar, reativar e excluir alteram uma só linha.

- Arquivar: `update({ is_archived: true, is_default: false })` por `id` e `version`.
- Reativar: `update({ is_archived: false })` por `id` e `version`; nome repetido devolve `23505`.
- Excluir: `delete` por `id`; em uso devolve `23503`.

### 2.4 Permissões

RLS ligada nas três tabelas. Toda policy é `to authenticated` e usa `(select private.is_active_user())`; `update` leva `using` e `with check`.

| Objeto | `anon` | `authenticated` |
| --- | --- | --- |
| `material_types` | Nada | `select` |
| `printers` | Nada | `select`, `insert`, `update`, `delete` |
| `printer_material_powers` | Nada | `select`, `insert`, `delete` |
| As três funções | Nada | `execute` |
| `private.check_printer_powers` | Nada | Só por trigger |

Como não há papéis, um usuário ativo que chame o banco sem a tela pode fazer o mesmo que faria nela. As regras de integridade continuam valendo.

### 2.5 Dados iniciais

A migration insere a A1 Mini com `is_default` e `has_estimated_power` verdadeiros e as potências de PLA e PETG, localizando os tipos pelo nome. Sem usuário na sessão, o autor é nulo ("Sistema", D33).

### 2.6 Obrigação das próximas specs

A 008 e a 010 devem referenciar `printers (id)` com `on delete restrict` e índice, sem depender dela para exibir valores: simulação e produto guardam retrato.

## 3. Domínio

```ts
// core/decimalMath.ts — única porta para o decimal.js
compareDecimals(a: Decimal, b: Decimal): -1 | 0 | 1
addDecimals(a: Decimal, b: Decimal): Decimal
divideDecimals(a: Decimal, b: Decimal, scale?: number): Decimal   // 10 casas por padrão

// features/printers/domain/entities.ts
type MaterialType = { id: string; name: string };
type MaterialPower = { materialTypeId: string; materialName: string; power: Decimal };
type PrinterSummary = {
  id: string; name: string; manufacturer: string | null; model: string | null;
  purchasePrice: Decimal | null; lifespanHours: number | null; defaultPower: Decimal | null;
  isDefault: boolean; isArchived: boolean;
};
type Printer = PrinterSummary & RecordInfo & {
  maxPower: Decimal | null; standbyPower: Decimal | null;
  maintenanceCostPerHour: Decimal | null; notes: string | null;
  materialPowers: MaterialPower[]; hasEstimatedPower: boolean;
};
type PrinterInput = {
  name: string; manufacturer: string | null; model: string | null;
  purchasePrice: Decimal | null; lifespanHours: number | null; defaultPower: Decimal | null;
  maxPower: Decimal | null; standbyPower: Decimal | null;
  maintenanceCostPerHour: Decimal | null; notes: string | null;
  materialPowers: { materialTypeId: string; power: Decimal }[];
};

// features/printers/domain/printerRules.ts
type MissingField = 'purchasePrice' | 'lifespanHours' | 'defaultPower';
missingForSimulation(printer): MissingField[]
depreciationPerHour(purchasePrice: Decimal | null, lifespanHours: number | null): Decimal | null
isMaxPowerValid(maxPower: Decimal | null, averages: (Decimal | null)[]): boolean
suggestPower(
  printer: Pick<Printer, 'defaultPower' | 'materialPowers'>,
  materials: { materialTypeId: string; weight: Decimal }[],
): Decimal | null

// features/printers/domain/PrinterRepository.ts
interface PrinterRepository {
  list(params: PrinterListParams): Promise<Page<PrinterSummary>>;
  get(id: string): Promise<Printer | null>;
  listMaterialTypes(): Promise<MaterialType[]>;
  create(input: PrinterInput): Promise<string>;
  update(target: { id: string; version: number }, input: PrinterInput): Promise<string>;
  setDefault(target): Promise<void>;
  archive(target): Promise<void>;
  reactivate(target): Promise<void>;
  remove(id: string): Promise<void>;
}
```

- **`suggestPower`:** soma os pesos por tipo, escolhe o maior total e, em empate, a maior potência. A potência de cada tipo é a dele ou a padrão. Lista vazia devolve a padrão; sem nenhuma potência, `null`.
- `lifespanHours` é `number` porque é inteiro exato; a D34 trata de decimais.
- **Dependência nova:** `decimal.js` 10.6.0, com tipos próprios e sem dependências. A divisão exata é necessária aqui, e a 007 pode reaproveitar o módulo. Só `decimalMath.ts` importa a biblioteca (regra do ESLint).

## 4. Dados

- **Lista:** `id, name, manufacturer, model, purchase_price::text, lifespan_hours, default_power_w::text, is_default, is_archived`, com `.range()`, `count: 'exact'` e desempate por `id`.
- **Detalhe:** acrescenta as outras colunas, `creator` e `editor` e `powers:printer_material_powers(material_type_id, power_w::text, material:material_types(name))`.
- **Busca:** `ilike` em `search_text` com `escapeSearch`. **Ordenação:** `name` e `power`, este traduzido para `default_power_w`.
- Os tipos vêm de `database.types.ts`. Os decimais gerados como `number` são convertidos só no mapper (P10).
- **As funções devolvem só o `id`.** Um `select` encadeado à `rpc` leria as potências por tipo no estado anterior à gravação, porque a leitura e a função fazem parte do mesmo comando. A tela de detalhe consulta de novo. Assim, uma falha na releitura também não parece falha ao salvar.

| Situação | Código | Tratamento |
| --- | --- | --- |
| Nome repetido ao salvar | `23505` → `DUPLICATE` | Erro no campo Nome |
| Nome repetido ao reativar | `23505` → `DUPLICATE` | Mensagem própria da spec §7 |
| Excluir em uso | `23503` → `IN_USE` | Mensagem própria e "Arquivar" |
| Versão antiga | `CF001` ou zero linhas → `CONFLICT` | `ConflictDialog` ou "Recarregar" |
| Inexistente ou conta desativada | `CF002` ou zero linhas → `NOT_FOUND` | Padrão da 003, com conferência do perfil |

## 5. TanStack Query

| Consulta | Chave | `staleTime` |
| --- | --- | --- |
| Lista | `printerKeys.list(params)` | 30 s, com `keepPreviousData` |
| Detalhe | `printerKeys.detail(id)` | 0 |
| Edição | `printerKeys.detail(id)`, esperando a leitura após a montagem | 0, `refetchOnMount: 'always'` |
| Tipos de material | `['material-types', 'list']` | 30 s |

- Toda gravação invalida `printerKeys.all`: trocar a padrão muda duas impressoras. Excluir também remove o detalhe do cache.
- Diferença do padrão da 003: `detail(id)` não recebe a resposta, pois a gravação devolve só o `id`.
- Sem cache otimista (D35).

## 6. Rotas e telas

| Caminho | Página | Proteção |
| --- | --- | --- |
| `/printers` | `PrinterListPage` | `ProtectedLayout` e policies `is_active_user()` |
| `/printers/new` | `NewPrinterPage` | Idem |
| `/printers/:id` | `PrinterDetailPage` | Idem |
| `/printers/:id/edit` | `EditPrinterPage` | Idem |

Todas em lazy loading. `/printers` sai da lista de áreas em construção. O `:id` é validado como UUID antes da consulta; inválido mostra "Registro não encontrado".

**Formulário**

- Usa `useRecordForm`, `UnsavedChangesGuard`, `ConflictDialog` e `FormFailure`. `DUPLICATE` vai para `name`.
- Seções: Identificação; Aquisição e vida útil; Consumo; Manutenção e observações.
- **Consumo por tipo:** um campo por tipo de material, em ordem alfabética, dentro de `fieldset`. A lista une os tipos cadastrados aos que a impressora já tem, para que nenhum seja perdido ao salvar. Campo vazio não é enviado.
- **Schema Zod:** `decimalField` ganha `positive`, `max` e `integer`. O `superRefine` confere a potência máxima e põe o erro em `maxPower`. Textos passam por `trim` e vazio vira `null`.
- `DepreciationPreview` observa só os dois campos e mostra `—` enquanto algum for vazio ou inválido. Fica em região `aria-live="polite"`.
- `PowerInput` é um `DecimalInput` com `W`; a manutenção usa `MoneyInput` com 4 casas.

**Detalhe e ações**

- `PrinterActions` usa a versão exibida. Conflito mostra a mensagem com "Recarregar", sem repetir a ação.
- O diálogo de exclusão recusada fecha e a mensagem aparece no topo, com "Arquivar", que abre a confirmação de arquivamento.
- `ConfirmDialog` usa botão destrutivo; serve para excluir e arquivar. Definir como padrão e reativar não pedem confirmação, pois são reversíveis.

## 7. Tratamento de erro

Erro de consulta fica na própria tela, com "Tentar novamente". Erro de gravação fica no campo ou no topo. Falha inesperada de renderização cai no `errorElement` da rota, com menu e cabeçalho utilizáveis. Nenhuma mensagem do banco é exibida.

## 8. Testes

| Tipo | Cobertura |
| --- | --- |
| Unitário | `decimalMath`; formatos; limites de campo; completude, depreciação, potência máxima e sugerida (tipo, padrão, vários rolos do mesmo tipo, empate, sem potência); mapper com decimal além da precisão de `number` |
| Integração (MSW) | Quatro estados da lista, busca, filtros, marcas; formulário, depreciação ao digitar, erros, conflito; detalhe, padrão, arquivar, reativar, excluir e excluir em uso |
| Banco (pgTAP) | Cada policy com acesso permitido e negado (`anon` e conta desativada); constraints; dados iniciais; as três funções, com `CF001`, `CF002` e desfazer completo em erro; exclusão com tabela de teste que referencia a impressora |
| E2E (Playwright) | Cadastro completo só por teclado, filtro após atualizar, falta de rede e 360 px |
| Docker, com Supabase local | Dois usuários reais em conflito, A1 Mini inicial, gravação de decimal conferida no banco e CSP sem violação |

- **Regra dupla de completude:** a mesma tabela de casos (as oito combinações dos três campos) é usada no teste do `domain/` e no pgTAP.
- **Atualização repetida (CA-004-10):** `dbMigrate.test.ts` aplica as migrations do projeto, edita ou exclui a A1 Mini e aplica de novo.
- **Testes que mudam, sem perder critério:** `routes.test.tsx` tira `/printers` dos casos "em construção"; `tests/e2e/fakeSupabase.ts` passa a responder às consultas de impressoras, pois `navigation.spec.ts` abre a área.
- `06` e `07` conferem dados iniciais e supõem o banco local recém-criado (`db:reset`). O teste Docker limpa o que criar e não altera a A1 Mini.

## 9. Verificar na implementação

A T001 registra em `architecture.md`.

| ID | Verificar | Se falhar |
| --- | --- | --- |
| P13 | `CF001` e `CF002` chegam em `error.code` pela `rpc`, e parâmetro `numeric` aceita texto sem perder precisão. | Receber decimais como `text` e converter na função |
| P14 | `decimal.js` funciona na imagem sem violar a CSP. | Trocar por `big.js` ou por divisão com `BigInt`, só em `decimalMath.ts` |

## 10. Decisões

| ID | Decisão | Motivo |
| --- | --- | --- |
| D37 | Aritmética decimal por `decimal.js`, só em `core/decimalMath.ts`. | Divisão exata sem espalhar a biblioteca. |
| D38 | `material_types` nasce na 004, só com nome; a 005 a estende. Antecipa o RF-005-01. | A potência por tipo precisa de um vínculo real. |
| D39 | Função de gravação devolve só o `id`; a tela relê o registro. | A leitura no mesmo comando veria as linhas filhas antigas. |
| D40 | Regra usada em filtro no servidor pode virar coluna gerada, com teste que a mantém igual ao `domain/`. | Filtro e paginação precisam dela no banco. |

## 11. Riscos

- **Primeira tela com banco real:** é aqui que os padrões da 003 encontram o PostgREST. O teste Docker com dois usuários entra para isso; ajuste nas peças comuns deve manter os testes da 003.
- **Instalação existente:** a imagem nova exige `db migrate`. Sem ela, a tela de impressoras mostra erro; as outras áreas continuam. O README avisa.
- **Projeto hospedado:** a migration da 003 ainda não foi conferida nele. Aplicar as três juntas e conferir a A1 Mini é passo manual do usuário.
- **Backup (014):** colunas geradas não podem ser inseridas, e a importação deve ignorá-las.

## 12. Referências

- [Funções no PostgREST](https://docs.postgrest.org/en/stable/references/api/functions.html)
- [`decimal.js`](https://github.com/MikeMcl/decimal.js)
