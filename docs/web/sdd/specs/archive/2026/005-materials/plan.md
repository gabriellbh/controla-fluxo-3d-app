# Plano técnico — 005

O SQL e as assinaturas abaixo são projeto, não código aplicado.

## 1. Estrutura

```text
src/
├── app/router.tsx                       # altera: oito rotas de /materials
├── core/
│   ├── decimalMath.ts                   # altera: multiplyDecimals
│   └── errors/{AppError,errorMapper}.ts # altera: MISSING_REFERENCE
├── features/materials/
│   ├── domain/
│   │   ├── entities.ts                  # MaterialType, MaterialTypeOption, Roll e entradas
│   │   ├── MaterialTypeRepository.ts, RollRepository.ts
│   │   └── rollRules.ts                 # custos e identificação do rolo
│   ├── data/
│   │   ├── materialTypeMapper.ts, materialTypeDatasource.ts, materialTypeRepository.ts
│   │   └── rollMapper.ts, rollDatasource.ts, rollRepository.ts
│   └── presentation/
│       ├── materialKeys.ts, MaterialsNav.tsx
│       ├── types/   # hooks, schema, lista, detalhe, formulário, ações, NewTypeDialog
│       └── rolls/   # hooks, schema, lista, detalhe, formulário, ações, CostPreview
├── features/printers/                   # altera: usa as peças comuns e os tipos de materials
├── shared/
│   ├── lib/{fieldSchemas,format}.ts     # altera: optionalText, dateField, formatCostPerKg
│   ├── lib/{dates,uuid}.ts              # cria
│   └── ui/                              # cria ou recebe de printers (§6)
└── testing/materials/                   # cria: servidor simulado, fora da imagem
supabase/
├── migrations/<timestamp>_extend_material_types.sql
├── migrations/<timestamp>_create_filament_rolls.sql
└── tests/06_material_types.test.sql (altera), 08_filament_rolls.test.sql
tests/
├── e2e/materials.spec.ts
└── docker/materials.test.ts
```

`features/materials` passa a ser a dona dos tipos. `features/printers` importa dela o tipo `MaterialTypeOption` e o hook `useMaterialTypes`, e perde `listMaterialTypes` e a chave própria. A dependência tem um só sentido: `materials` não importa `printers`.

## 2. Banco

Duas migrations, nesta ordem. Nenhuma grava em mais de uma tabela por operação, então **não há `rpc`**: toda alteração é um `update` por `id` e `version`.

### 2.1 `extend_material_types`

```sql
alter table public.material_types
  add column default_cost_per_kg numeric(18, 6)
    constraint material_types_default_cost_check
    check (default_cost_per_kg between 0 and 999999999999),
  add column default_cost_updated_at timestamptz;

create function private.stamp_default_cost() returns trigger
language plpgsql security invoker set search_path = '' as $$
begin
  if new.default_cost_per_kg is null then
    new.default_cost_updated_at := null;
  elsif tg_op = 'INSERT' or new.default_cost_per_kg is distinct from old.default_cost_per_kg then
    new.default_cost_updated_at := now();
  else
    new.default_cost_updated_at := old.default_cost_updated_at;
  end if;
  return new;
end $$;
revoke all on function private.stamp_default_cost() from public, anon, authenticated;

create trigger material_types_stamp_cost before insert or update on public.material_types
  for each row execute function private.stamp_default_cost();
```

- A data é do banco; o valor enviado pelo navegador é ignorado, como na D31.
- Acrescenta `grant insert, update, delete` a `authenticated` e as três policies de escrita.
- Não altera nem recria linhas: tipos editados ou excluídos continuam como estão.

### 2.2 `create_filament_rolls`

```sql
create table public.filament_rolls (
  …padrão da constituição §5,
  material_type_id uuid not null references public.material_types (id) on delete restrict,
  brand text check (brand = btrim(brand) and char_length(brand) between 1 and 100),
  color text check (color = btrim(color) and char_length(color) between 1 and 100),
  net_weight_g numeric(8, 2) not null check (net_weight_g > 0),
  purchase_price numeric(8, 2) not null check (purchase_price >= 0),
  shipping_cost numeric(8, 2) not null default 0 check (shipping_cost >= 0),
  purchase_date date check (
    purchase_date between date '2000-01-01' and (now() at time zone 'America/Sao_Paulo')::date
  ),
  notes text check (notes = btrim(notes) and char_length(notes) between 1 and 2000),
  is_archived boolean not null default false,
  cost_per_gram numeric generated always as (
    (purchase_price + shipping_cost) / nullif(net_weight_g, 0)
  ) stored,
  search_text text not null generated always as (
    coalesce(brand, '') || ' ' || coalesce(color, '')
  ) stored
);
create index filament_rolls_material_type_idx on public.filament_rolls (material_type_id);
```

- No projeto, todo `check` recebe nome explícito.
- **`nullif`:** a coluna gerada é calculada antes dos `check`. Sem ele, peso zero daria erro de divisão em vez de `23514`.
- **`cost_per_gram`** existe só para ordenar no servidor (D40). A tela exibe o valor do `domain/`.
- **Data com `now()`:** o PostgreSQL supõe que a condição de um `check` não muda com o tempo. Aqui ela só passa de falsa a verdadeira, então linha aceita continua válida, inclusive em uma restauração. P15 confirma que o banco aceita a expressão.
- **Folga do custo copiado:** o maior custo por kg possível é R$ 199.999.998.000, com 0,01 g e valores máximos. Cabe no limite do custo padrão.

### 2.3 Permissões

RLS ligada. Toda policy é `to authenticated` e usa `(select private.is_active_user())`; `update` leva `using` e `with check`.

| Objeto | `anon` | `authenticated` |
| --- | --- | --- |
| `material_types` | Nada | `select`, `insert`, `update`, `delete` |
| `filament_rolls` | Nada | `select`, `insert`, `update`, `delete` |
| `private.stamp_default_cost` | Nada | Só por trigger |

### 2.4 Obrigação da 008

Referenciar `filament_rolls (id)` e `material_types (id)` com `on delete restrict` e índice, sem depender deles para exibir valores: a simulação guarda retrato.

## 3. Domínio

```ts
// core/decimalMath.ts
multiplyDecimals(a: Decimal, b: Decimal): Decimal

// features/materials/domain/entities.ts
type MaterialTypeOption = { id: string; name: string };
type MaterialTypeSummary = MaterialTypeOption & {
  defaultCostPerKg: Decimal | null; defaultCostUpdatedAt: string | null;
};
type MaterialType = MaterialTypeSummary & RecordInfo;
type MaterialTypeInput = { name: string; defaultCostPerKg: Decimal | null };

type RollCostData = { netWeight: Decimal; purchasePrice: Decimal; shippingCost: Decimal };
type RollSummary = RollCostData & {
  id: string; materialName: string; brand: string | null; color: string | null;
  purchaseDate: string | null; createdAt: string; isArchived: boolean;
};
type Roll = RollSummary & RecordInfo & {
  notes: string | null;
  materialType: MaterialTypeOption & { version: number; defaultCostPerKg: Decimal | null };
};
type RollInput = RollCostData & {
  materialTypeId: string; brand: string | null; color: string | null;
  purchaseDate: string | null; notes: string | null;
};

// features/materials/domain/rollRules.ts
rollTotalCost(roll: Pick<RollCostData, 'purchasePrice' | 'shippingCost'>): Decimal
rollCostPerGram(roll: RollCostData): Decimal              // 10 casas
rollCostPerKg(roll: RollCostData, scale?: number): Decimal // 10 casas por padrão
rollCostFor(roll: RollCostData, grams: Decimal): Decimal   // multiplica antes de dividir
defaultCostFrom(roll: RollCostData): Decimal               // custo por kg com 6 casas
rollLabel(roll: { materialName: string; brand: string | null; color: string | null }): string

// repositórios
interface MaterialTypeRepository {
  listOptions(): Promise<MaterialTypeOption[]>;
  list(params: { search: string; sort: string; page: number }): Promise<Page<MaterialTypeSummary>>;
  get(id: string): Promise<MaterialType | null>;
  create(input: MaterialTypeInput): Promise<string>;
  update(target: Target, input: MaterialTypeInput): Promise<string>;
  setDefaultCost(target: Target, costPerKg: Decimal): Promise<void>;
  remove(id: string): Promise<void>;
}
interface RollRepository {
  list(params: RollListParams): Promise<Page<RollSummary>>;
  get(id: string): Promise<Roll | null>;
  create(input: RollInput): Promise<string>;
  update(target: Target, input: RollInput): Promise<string>;
  archive(target: Target): Promise<void>;
  reactivate(target: Target): Promise<void>;
  remove(id: string): Promise<void>;
}
```

`Target` é `{ id: string; version: number }`. **Exatidão do CA-005-06:** `rollCostFor` calcula `total × gramas ÷ peso`, com a divisão por último, e devolve 100 exato. A 007 recebe o custo por kg; ao planejá-la, decida se o motor usa esta função para rolos.

## 4. Dados

- **Lista de rolos:** decimais com `::text`, `type:material_types(name)`, `.range()`, `count: 'exact'` e desempate por `id`. A ordenação permite `created`, `cost` e `date`, traduzidas para `created_at`, `cost_per_gram` e `purchase_date`, sempre com `nullsFirst: false`.
- **Detalhe do rolo:** acrescenta observações, versão, autoria e `type:material_types(id, name, version, default_cost_per_kg::text)`.
- **Busca:** `ilike` com `escapeSearch`, em `search_text` (rolos) e `name` (tipos).
- **Opções de tipo:** `id, name`, em ordem alfabética, sem paginação.
- **Gravação:** `insert` ou `update` com `.select('id')`. A tela relê o registro, como na 004.
- **Copiar o custo:** `update` de `default_cost_per_kg` no tipo, por `id` e `version` lidos junto com o rolo. Grava o valor mostrado na confirmação.

| Situação | Código | Tratamento |
| --- | --- | --- |
| Nome de tipo repetido | `23505` → `DUPLICATE` | Erro no campo Nome |
| Excluir em uso | `23503` no `delete` → `IN_USE` | Mensagem própria; "Arquivar" só para rolo |
| Tipo excluído ao salvar | `23503` no `insert`, `update` ou `rpc` → `MISSING_REFERENCE` | Campo Tipo, no rolo; topo, na impressora |
| Versão antiga | Zero linhas → `resolveMissedWrite` → `CONFLICT` | `ConflictDialog` ou "Recarregar" |
| Inexistente | Zero linhas → `NOT_FOUND` | Padrão da 003 |

O banco usa `23503` nos dois sentidos, e só o repositório sabe qual operação fez. Por isso, a troca para `MISSING_REFERENCE` ocorre nele, em `create` e `update` de rolos e impressoras. `errorMapper` não muda para os demais.

## 5. TanStack Query

| Consulta | Chave | `staleTime` |
| --- | --- | --- |
| Opções de tipo | `['material-types', 'options']` | 30 s |
| Lista de tipos | `['material-types', 'list', params]` | 30 s, com `keepPreviousData` |
| Detalhe do tipo | `['material-types', 'detail', id]` | 0 |
| Lista de rolos | `['rolls', 'list', params]` | 30 s, com `keepPreviousData` |
| Detalhe do rolo | `['rolls', 'detail', id]` | 0 |

- **Gravar rolo:** invalida `['rolls']`.
- **Gravar tipo ou copiar custo:** invalida `['material-types']` e `['rolls']`, porque os rolos mostram o nome e o custo do tipo.
- O detalhe da impressora tem `staleTime` 0 e já é relido ao abrir; não precisa de invalidação.
- Edição usa `refetchOnMount: 'always'` e espera a leitura, como na 004. Excluir remove o detalhe do cache. Sem cache otimista (D35).

## 6. Rotas e telas

As oito rotas da spec §7 ficam sob `ProtectedLayout`, em lazy loading, com a mesma proteção no banco por `is_active_user()`. `/materials` só sai da lista de áreas em construção quando a lista de rolos existir. Rotas fixas (`types`, `new`) vencem `:id` no React Router. Todo `:id` e `?from=` é validado como UUID antes da consulta.

**Peças que saem de `features/printers` para `shared/ui`, sem mudar o comportamento**

| Hoje | Passa a ser |
| --- | --- |
| `QueryState` | `query-state.tsx` |
| `PrinterFilter` | `filter-select.tsx`, com `disabled` opcional |
| `PrinterBadge` | `badge.tsx` |
| `PrinterDecimalField` | `decimal-field.tsx`, genérico no tipo do formulário |
| `PrinterNotFound` | `record-not-found.tsx`, recebe o endereço da lista |
| `ActionFailure` | `action-failure.tsx`, recebe mensagens, endereço da lista e a ação de arquivar opcional |
| `Section` e `Values` de `PrinterDetails` | `detail-section.tsx` |
| `Section` de `PrinterFormFields` | `form-section.tsx` |
| `optionalText` e a checagem de UUID | `fieldSchemas.ts` e `shared/lib/uuid.ts` |

**Peças novas ou alteradas**

- `ConfirmDialog` ganha `confirmVariant`; o padrão continua destrutivo. Copiar o custo usa o botão comum.
- `MoneyInput` e `DecimalInput` ganham `minDecimals`, igual a `decimals` por padrão. O custo padrão usa 6 e 2: mostra `110,00` e `133,333333`, não `110,000000`.
- `WeightInput`: `DecimalInput` com `g`.
- `DateInput`: `<input type="date">` nativo, sem biblioteca. O campo nativo entrega texto vazio quando a data está incompleta, e ela seria salva como "não informada". Por isso, o componente lê `validity.badInput` ao soltar a tecla e ao sair do campo e passa ao formulário um marcador que `dateField` recusa. O campo é não controlado, para o React não apagar o que está sendo digitado.
- `shared/lib/dates.ts`: `todayInSaoPaulo(now?: Date)` devolve `AAAA-MM-DD`. `dateField` compara textos ISO.
- `MaterialsNav`: `nav` com dois links e `aria-current`.

**Formulário do rolo**

- Usa `useRecordForm`, `UnsavedChangesGuard`, `ConflictDialog` e `FormFailure`, com `MISSING_REFERENCE` ligado a `materialTypeId`. Ao receber esse erro, atualiza as opções. O texto exibido é o da spec §7.
- Valor que não está mais nas opções aparece como "Escolha um tipo". Na edição, o tipo atual do rolo é unido às opções carregadas.
- `CostPreview` observa peso, preço e frete, em `aria-live="polite"`. Frete vazio conta como zero; peso ou preço inválido mostra `—`.
- **`NewTypeDialog`** é renderizado **fora** do `<form>` do rolo: no React, o envio de um formulário dentro de um diálogo sobe pela árvore e salvaria o rolo. Depois de criar, atualiza as opções e seleciona o tipo novo. Nome repetido mostra o erro no campo e atualiza as opções.
- **Duplicar** usa o mesmo formulário com `roll = null` e valores iniciais do rolo de `?from=`, sem a data.

**Formulário da impressora:** ao receber `MISSING_REFERENCE`, consulta os tipos de novo e monta a mensagem do topo com os nomes que têm potência preenchida e não existem mais.

## 7. Tratamento de erro

Erro de consulta fica na própria tela, com "Tentar novamente". Erro de gravação fica no campo, no diálogo ou no topo. Falha inesperada de renderização cai no `errorElement` da rota. Nenhuma mensagem do banco é exibida.

## 8. Testes

| Tipo | Cobertura |
| --- | --- |
| Unitário | `multiplyDecimals`; custos, CA-005-01, CA-005-06 e CA-005-07; identificação do rolo; `dateField` perto da meia-noite de São Paulo; schemas; mappers com decimal além da precisão de `number` |
| Integração (MSW) | Quatro estados das duas listas, busca, filtros, ordenação; formulários, cálculo ao digitar, criar tipo na hora, data incompleta, conflito, tipo excluído; duplicar, copiar custo, arquivar, reativar, excluir e excluir em uso |
| Banco (pgTAP) | Cada operação com acesso permitido e negado (`anon` e conta desativada); constraints; data do custo; tipo em uso por rolo e por impressora; rolo em uso por tabela de teste |
| E2E (Playwright) | Cadastro de rolo só por teclado, com tipo criado na hora; filtro após atualizar; falta de rede; 360 px |
| Docker, com Supabase local | Dois usuários em conflito, valores exatos no banco, cópia do custo, exclusão recusada do PLA e CSP sem violação |

- **Regra dupla do custo por grama:** a mesma tabela de casos é usada no teste do `domain/` e no pgTAP, comparada com 6 casas.
- **`06_material_types.test.sql`:** três verificações da 004 recusam escrita a usuário ativo. Elas passam a exigir que a escrita seja aceita, pois esta spec substitui a regra. As de `anon` e conta desativada ficam mais completas.
- **Testes de impressoras:** a mudança das peças comuns não pode alterar nenhuma verificação existente; só imports e o lugar dos testes.
- **Playwright:** `fakeSupabase.ts` passa a responder a rolos e tipos pelo servidor de materiais, com um único conjunto de tipos para as duas áreas.
- **Limpeza do teste Docker:** remove rolos e tipos criados e não altera PLA, PETG, ABS, TPU nem a A1 Mini.

## 9. Verificar na implementação

Registrar em `architecture.md`.

| ID | Verificar | Se falhar |
| --- | --- | --- |
| P15 | O PostgreSQL do projeto aceita `now()` no `check` da data, e `supabase db lint` não reclama. | Trigger `before insert or update` que recusa com `23514` |
| P16 | `<input type="date">` funciona no uso por teclado e detecta data incompleta no Chromium do Playwright. | Campo de texto `DD/MM/AAAA` |

## 10. Decisões

| ID | Decisão | Motivo |
| --- | --- | --- |
| D41 | O custo padrão é escolhido pelo usuário, com até 6 casas; a data dele é gravada por trigger só quando o valor muda. | A cópia de um rolo não pode perder precisão, e a data não pode depender do navegador. |
| D42 | `features/materials` é a dona dos tipos de material; `printers` a consome, em um só sentido. | Uma só consulta e uma só chave de cache. |
| D43 | `23503` ao gravar vira `MISSING_REFERENCE`, no repositório; ao excluir, continua `IN_USE`. | O mesmo código do banco tem dois significados. |
| D44 | Data digitada em campo nativo, sem biblioteca. | Evita dependência e atrito com a CSP. |

## 11. Riscos

- **Impressoras mudam de lugar internamente:** a T002 mexe em telas já validadas. Ela é só reorganização e termina com todos os testes da 004 passando.
- **Formato da data:** o campo nativo segue o idioma do navegador. Em um navegador em inglês, aparece `MM/DD/AAAA`; o valor gravado é o mesmo.
- **Relógio do computador adiantado:** a tela pode aceitar uma data que o banco recusa. O usuário vê um erro genérico, e nada é gravado.
- **Instalação existente:** a imagem nova exige `db migrate`. Sem ela, Materiais mostra erro. O README avisa.
- **Projeto hospedado:** as migrations da 003 e da 004 ainda não foram conferidas nele. As desta spec entram na mesma conferência manual.
- **Backup (014):** colunas geradas não podem ser inseridas, e `default_cost_updated_at` é redefinida pelo trigger. Soma-se à P12.

## 12. Referências

- [Constraints no PostgreSQL](https://www.postgresql.org/docs/17/ddl-constraints.html)
- [Colunas geradas no PostgreSQL](https://www.postgresql.org/docs/17/ddl-generated-columns.html)
