# Plano técnico — 009

O SQL e as assinaturas abaixo são projeto, não código aplicado. Requisitos em [`spec.md`](spec.md).

## 1. Ideia central

O formulário e o cálculo da 008 são reaproveitados. Na edição e na cópia, uma camada de **valores salvos** fica por cima dos cadastros atuais antes de `simulate`:

```text
cadastros atuais ─┐
                  ├─► withSaved() ─► simulate() ─► keepSavedResult() ─► tela e gravação
valores salvos ───┘
```

- Valor presente na camada vence; ausente (`null`) usa o cadastro.
- Trocar um item faz a camada dele deixar de valer. Escolher o original de novo a traz de volta.
- **Atualizar parâmetros** esvazia a camada, exceto no que não tem valor atual.
- Simulação nova não tem camada: o comportamento da 008 não muda.

## 2. Estrutura

```text
src/
├── app/router.tsx                          # altera: /simulations/compare e /simulations/:id/edit
├── shared/lib/dates.ts                     # altera: limites de um dia em São Paulo
├── features/simulations/
│   ├── domain/
│   │   ├── entities.ts, SimulationRepository.ts, simulate.ts, snapshot.ts, compareChannels.ts  # alteram
│   │   ├── savedValues.ts                  # cria: camada, trocas, volta ao original
│   │   ├── keepSavedResult.ts              # cria: mantém o resultado se nada do cálculo mudou
│   │   ├── parameterUpdate.ts              # cria: diferenças, substitutos, atualização
│   │   ├── copyName.ts                     # cria
│   │   └── compareSimulations.ts           # cria: linhas, diferenças e destaques
│   ├── data/{simulationMapper,simulationDatasource,simulationRepository}.ts                    # alteram
│   └── presentation/
│       ├── SimulationListPage.tsx, simulationColumns.tsx, SimulationActions.tsx,
│       │   SimulationDetailPage.tsx, NewSimulationPage.tsx, useSimulations.ts, simulationKeys.ts  # alteram
│       ├── list/                           # cria: filtros, período, seleção
│       ├── EditSimulationPage.tsx          # cria
│       ├── compare/                        # cria: CompareSimulationsPage, ComparisonTable
│       └── form/                           # altera; cria toFormValues.ts, ParameterNotice.tsx,
│                                           #   ParameterUpdateDialog.tsx
├── features/{printers,channels}/           # alteram: listOptions() com arquivados
└── testing/simulations/                    # altera
supabase/
├── migrations/<timestamp>_edit_simulations.sql
└── tests/11_simulations.test.sql           # altera; 12_edit_simulations.test.sql  # cria
tests/{e2e,docker}/                         # alteram
```

## 3. Banco

Uma migration. Não há tabela, coluna nem índice novo: os índices por data, impressora, canal e tipo existem desde a 008.

### 3.1 Permissões

| Objeto | `anon` | `authenticated` antes | `authenticated` depois |
| --- | --- | --- | --- |
| `simulations` | Nada | `select`, `insert`, `update (status)` | `select`, `insert`, `update`, `delete` |
| `simulation_materials` | Nada | `select`, `insert` | `select`, `insert`, `delete` |
| `create_simulation` | Nada | `execute` | Sem mudança |
| `update_simulation` | Nada | — | `execute` |

```sql
grant update, delete on public.simulations to authenticated;
grant delete on public.simulation_materials to authenticated;

drop policy simulations_update on public.simulations;
create policy simulations_update on public.simulations
  for update to authenticated
  using ((select private.is_active_user()))
  with check ((select private.is_active_user()));
create policy simulations_delete on public.simulations
  for delete to authenticated using ((select private.is_active_user()));

-- Material só muda na transação que gravou a simulação: nela, now() é igual a updated_at.
drop policy simulation_materials_insert on public.simulation_materials;
create policy simulation_materials_insert on public.simulation_materials
  for insert to authenticated
  with check (
    (select private.is_active_user())
    and exists (select 1 from public.simulations s
                 where s.id = simulation_id and s.updated_at = now())
  );
create policy simulation_materials_delete on public.simulation_materials
  for delete to authenticated
  using (
    (select private.is_active_user())
    and exists (select 1 from public.simulations s
                 where s.id = simulation_id and s.updated_at = now())
  );
```

- O trigger `track_record` define `updated_at = now()` na criação e na edição, então a mesma condição serve às duas funções e substitui a de `created_at`.
- `id`, datas, autoria e versão continuam protegidos pelo trigger (D31).
- Não há `update` em `simulation_materials`: a edição apaga e insere.
- Excluir a simulação apaga os materiais pelo `on delete cascade`, que não passa pela RLS.

### 3.2 Função

```sql
update_simulation(p_id uuid, p_version integer, p_simulation jsonb, p_materials jsonb) returns uuid
-- plpgsql, security invoker, set search_path = ''; execute revogado de public e anon
```

1. Recusa `p_materials` que não seja lista com ao menos um item (`23514`), como na criação.
2. `select … for update`; inexistente é `CF002`, versão diferente é `CF001`.
3. Atualiza a simulação com lista explícita de colunas. **`status` fica de fora** (RN-009-13): o valor enviado é ignorado.
4. Apaga e insere os materiais, com a posição pela ordem da lista. Vem depois do passo 3 por causa das policies.
5. Devolve só o `id` (D39).

`create_simulation` não muda. As colunas se repetem nas duas funções; um teste edita todas elas e compara com uma simulação criada com o mesmo conteúdo, para que uma coluna esquecida falhe.

**Mudar a situação** e **excluir** não precisam de função: `update({ status })` por `id` e `version`, e `delete` por `id`, ambos com `.select('id')`.

### 3.3 Obrigação das próximas specs

- **010:** referencia `simulations (id)` com `on delete set null`; acrescenta os produtos originados ao detalhe e ao aviso de exclusão, e conclui o CA-009-05.
- **014:** a condição dos materiais passa a depender de `updated_at`, não mais de `created_at`. Soma-se à P12.

## 4. Domínio

```ts
// entities.ts
type MaterialDraft = { …atual; savedLine: number | null };      // linha salva de origem
type MaterialCalculation = {
  type: MaterialTypeOption | null; roll: { id: string; label: string } | null;
  costPerKg: Decimal | null; cost: Decimal | null };
type Calculation = { …atual; rulesVersion: number; kept: Simulation | null };

// savedValues.ts — null usa o cadastro atual
type SavedValues = {
  printer: { id: string; name: string | null; purchasePrice: Decimal | null;
    lifespanHours: number | null; ownMaintenance: Decimal | null; power: Decimal | null };
  typeIds: string[];
  lines: { materialTypeId: string; materialName: string; rollId: string | null;
    rollLabel: string | null; costPerKg: Decimal | null }[];
  channel: { id: string; name: string | null; adjustments: ChannelAdjustments;
    packaging; commission; tax; fixedFee; margin: Decimal | null;
    fixedFeeBasis: FixedFeeBasis | null };
  tariff; laborCostPerHour; failureRate; generalMaintenance: Decimal | null };

savedValuesOf(simulation: Simulation): SavedValues
withSaved(draft, current: SimulationSources, saved: SavedValues): EffectiveSources
type EffectiveSources = SimulationSources & {
  savedLines: (SavedLine | null)[];                              // por linha do rascunho
  archived: { printer: boolean; channel: boolean; lines: boolean[] };
  powerToCheck: boolean };                                       // RN-009-09
withChannel(draft, channelId, saved?: SavedValues): SimulationDraft

// keepSavedResult.ts
keepSavedResult(calculation, draft, original: Simulation): Calculation

// parameterUpdate.ts
type Parameter = 'material' | 'printerPrice' | 'lifespan' | 'maintenance' | 'power' | 'tariff'
  | 'labor' | 'failureRate' | 'packaging' | 'commission' | 'tax' | 'fixedFee' | 'fixedFeeBasis' | 'margin';
type ParameterChange = { parameter: Parameter; line: number | null; before: ParameterValue;
  after: ParameterValue };                 // ParameterValue: Decimal | FixedFeeBasis | null
type Substitutes = { printerId?: string; channelId?: string; rolls: Record<number, string | null> };
planUpdate(draft, current, saved, substitutes): {
  unavailable: { printer: boolean; channel: boolean; lines: number[] };
  changes: ParameterChange[]; kept: Parameter[];
  before: Calculation; after: Calculation | null;                // null sem todos os substitutos
  draft: SimulationDraft; saved: SavedValues }

copyName(name: string): string
compareSimulations(items: Simulation[]): ComparisonRow[]
type ComparisonRow = { key: ComparisonKey; cells: { value: Decimal | null;
  difference: Decimal | null; highlight: 'lowestCost' | 'highestMargin' | null }[] };
```

**Camada de valores salvos**

- **Impressora e canal** só usam a camada quando o `id` do rascunho é o salvo. Outro `id` vem do cadastro atual.
- **Campo que estava ajustado ao salvar** entra no rascunho como ajuste e fica `null` na camada: "Voltar ao sugerido" leva ao cadastro atual (RN-009-11).
- **Potência:** a salva vale enquanto a impressora é a salva e o conjunto de tipos escolhidos é igual a `typeIds`. Linha ainda sem tipo não conta. Conjunto diferente usa as potências atuais da impressora; se ela está arquivada, a salva continua e `powerToCheck` é verdadeiro.
- **Manutenção:** salva da impressora vai para `ownMaintenance`; salva geral vai para `generalMaintenance`. Assim, `resolveMaintenance` cumpre a RN-009-07 sem mudança.
- **Material:** cada linha é resolvida sozinha. O mesmo tipo pode estar em uma linha salva com o custo antigo e em uma nova com o atual. A linha salva vale quando `savedLine`, tipo e rolo coincidem.
- **Item arquivado** é acrescentado às fontes a partir da camada; por isso continua escolhível e legível.
- **Canal:** `withChannel` para o canal salvo devolve os ajustes salvos dele; para outro, `null`. A troca pelo campo, a comparação e os substitutos usam a mesma função, e a linha da comparação segue igual ao resultado de escolhê-la.

**Resultado mantido (RN-009-04)**

- `keepSavedResult` compara impressora, canal, materiais, `batch` e `terms` com os salvos, por `compareDecimals`. Ficam fora o valor da hora sem tempo de trabalho e a margem no markup.
- Iguais: a tela mostra o resultado salvo, sem pendência, e `toSnapshot` parte do retrato original. Só mudam textos, nomes de itens e marcas de ajuste.
- Diferentes: vale o resultado do motor, com `PRICING_RULES_VERSION`.

**Atualização**

- As mudanças são a diferença entre `batch` e `terms` calculados com a camada atual e com a camada esvaziada. Ajustados não aparecem, porque têm o mesmo valor nos dois lados.
- Parâmetro sem valor atual continua na camada e entra em `kept`.
- Confirmar substitui a camada e aplica os substitutos ao rascunho. "Item original" passa a ser o que ficou.

**Comparação de simulações**

- Usa `perPiece` do motor e os valores salvos. Diferença e destaque partem dos valores arredondados a 2 casas, como aparecem, para que dois custos iguais na tela não recebam destaques diferentes.

## 5. Dados

```ts
interface SimulationRepository {
  list(params: SimulationListParams): Promise<Page<SimulationSummary>>;
  get(id): Promise<Simulation | null>;
  getMany(ids: string[]): Promise<Simulation[]>;            // na ordem pedida, sem as inexistentes
  create(snapshot): Promise<string>;
  update(target: Target, snapshot): Promise<string>;
  setStatus(target: Target, status: SimulationStatus): Promise<void>;   // substitui approve
  remove(id): Promise<void>;
}
type SimulationListParams = { search: string; from?: string; to?: string; status?: SimulationStatus;
  printer?: string; type?: string; channel?: string; sort: string; page: number };
```

- **Resumo:** acrescenta `printer_name`, `sales_channel_name`, `pieces` e `net_margin_percent::text`.
- **Busca:** `ilike` em `name`, com `escapeSearch`.
- **Tipo de material:** `material:simulation_materials!inner(position)` só quando há esse filtro, com `eq('material.material_type_id', type)`. O PostgREST agrupa por simulação, então ela aparece e é contada uma vez (P18).
- **Período:** `created_at >=` início do primeiro dia e `<` início do dia seguinte ao último. `saoPauloDayStart` usa `-03:00`: não há horário de verão desde 2019, e o sistema não tem dados anteriores.
- **Ordenação:** lista permitida `date`, `name`, `cost`, `price`, `margin`; nulos no fim e `id` como desempate.
- **Opções dos filtros:** `PrinterRepository.listOptions()` e `ChannelRepository.listOptions()` devolvem `{ id, name, isArchived }`, por nome. Tipos usam a consulta existente.
- **`update`:** o mapper da criação serve às duas funções.

| Situação | Código | Tratamento |
| --- | --- | --- |
| Alterada por outra pessoa | `CF001` ou zero linhas → `CONFLICT` | `ConflictDialog` no formulário; `ActionFailure` no detalhe |
| Excluída por outra pessoa | `CF002` ou zero linhas → `NOT_FOUND` | "Este registro foi excluído." e volta à lista |
| Item excluído ao salvar | `23503` → `MISSING_REFERENCE` | Como na 008: mensagem e nova consulta das fontes |
| Sem permissão | `42501` | Mensagem padrão do `errorMapper` |

## 6. TanStack Query

| Consulta | Chave | `staleTime` |
| --- | --- | --- |
| Lista | `['simulations', 'list', params]` | 30 s, com `keepPreviousData` |
| Detalhe e edição | `['simulations', 'detail', id]` | 0 |
| Comparação | `['simulations', 'compare', ids]` | 0 |
| Opções dos filtros | sob a chave raiz de cada feature | 30 s |

- **Edição:** abre só depois de reler a simulação e as fontes, como `EditPrinterPage`. Um refetch não troca o que está aberto; "Recarregar", no conflito, sim.
- **Salvar edição:** remove o detalhe do cache e invalida `['simulations']`.
- **Situação:** invalida `['simulations']`. **Excluir:** navega à lista, remove o detalhe do cache e invalida as listas.
- Sem cache otimista nem repetição automática (D35).

## 7. Rotas e telas

| Rota | Página | Proteção |
| --- | --- | --- |
| `/simulations` | `SimulationListPage` | `ProtectedLayout` e RLS |
| `/simulations/new?from=:id` | `NewSimulationPage` | Idem |
| `/simulations/compare?ids=a,b` | `CompareSimulationsPage` | Idem |
| `/simulations/:id/edit` | `EditSimulationPage` | Idem |

Todas em lazy loading. `compare` e `new` vencem `:id`. Parâmetros da lista: `q`, `from`, `to`, `status`, `printer`, `type`, `channel`, `sort` e `page`. Identificador inválido em `from` da cópia é registro inexistente; em `ids`, é ignorado, assim como repetições.

**Lista**

- **Seleção:** coluna comum do `DataTable`, com uma caixa por linha; o componente não muda. O estado é da página, com `id` e ordem de escolha: sobrevive a filtros e páginas, e some ao sair.
- **Barra de seleção:** `role="status"` na contagem. "Comparar" leva os `ids` ao endereço.
- **Período:** dois `DateInput`. Data incompleta não vai ao endereço. "Limpar filtros" remonta os campos, porque eles não são controlados. Início depois do fim desativa a consulta e mostra a mensagem.

**Formulário**

- `SimulationForm` recebe o modo: nova, cópia ou edição. `useSimulationModel` aplica `withSaved` e `keepSavedResult` quando há original, e `model.sources` passa a ser o efetivo; as seções continuam lendo dele.
- `toFormValues` transforma o retrato em textos. Campo ajustado vira texto; os outros, `null` (D56).
- `savedLine` acompanha cada linha de material no formulário, então remover uma não desloca as outras.
- A camada fica em estado da tela. O formulário guarda `parametersUpdated`, sem campo visível: atualizar parâmetros marca o formulário como alterado, e salvar o limpa pelo caminho normal do `useRecordForm`.
- **Edição:** "Salvar alterações" e "Cancelar", no lugar dos dois botões de salvar. O teste de preço continua sem gravar.
- **Cópia:** abre sem alteração pendente; sair sem mexer não avisa. Os dois botões da 008 continuam.

**Atualizar parâmetros**

- `ParameterNotice`, no topo do formulário, cita as diferenças e os itens arquivados. Some quando não há nenhum.
- `ParameterUpdateDialog` usa o `Dialog` com `ScrollLockOverlay` (D36): substitutos, tabela de anterior e novo, mantidos sem valor atual e efeito no custo unitário e no preço sugerido. No celular, a tabela vira lista.
- O plano mostrado é o aplicado. Se as fontes mudarem com o diálogo aberto, ele mostra os valores novos antes da confirmação.

**Detalhe:** Editar e Duplicar são links; Aprovar ou "Voltar para Em análise" e Excluir são ações, com `ConfirmDialog` só na exclusão.

**Comparação:** tabela com simulações nas colunas e nomes de linha fixos por `position: sticky`. O nome de cada simulação leva ao detalhe e vem com canal e situação. Destaques são `Badge` com "Menor custo" e "Maior margem".

## 8. Tratamento de erro

Segue a 008: erro de consulta na própria tela, com "Tentar novamente"; erro de gravação no campo ou no topo, com o formulário preenchido; falha de renderização no `errorElement` da rota. Falha nas opções de filtro desativa só aquele filtro. Nenhuma mensagem do banco é exibida.

## 9. Testes

| Tipo | Cobertura |
| --- | --- |
| Unitário | `withSaved` por item: mantido, trocado, de volta ao original, arquivado, ajustado; potência por mudança de tipo e de peso; mesma matéria-prima em linha salva e nova; `keepSavedResult` com versão antiga e decimais escritos de outra forma; `planUpdate` com cada parâmetro, ajustado, sem valor atual e com substitutos; `copyName` no limite; `compareSimulations` com diferença, empate, todas iguais e margem não aplicável; dia de São Paulo; `toFormValues` de ida e volta |
| Integração (MSW) | Filtros combinados e no endereço, período inválido, seleção entre páginas e limite de 4; edição só do nome, do peso, troca e volta; aviso, atualização confirmada e cancelada; conflito, excluída, falha de rede e saída sem salvar; cópia; situação; exclusão; comparação com 2 a 4, inexistente e endereço inválido |
| Banco (pgTAP) | `update_simulation` completa, com material inválido no fim, `CF001`, `CF002` e `status` ignorado; todas as colunas editadas; constraints na edição; materiais recusados fora da gravação; exclusão com cascata e cadastros mantidos; cada operação permitida a usuário ativo e negada a `anon` e a conta desativada |
| E2E (Playwright) | Editar, atualizar parâmetros, duplicar, comparar e excluir; seleção e diálogo pelo teclado; 360 px |
| Docker, com Supabase local | CA-009-01, CA-009-02 e CA-009-08 com valores exatos; filtro por tipo com dois materiais iguais e total correto; virada do dia; edição concorrente; CSP sem violação |

- **`11_simulations.test.sql`:** mudam só as verificações que a D55 impunha: retrato imutável, volta para Em análise e exclusão recusadas. A de material em simulação antiga passa a recuar `updated_at`.
- **Mesma transação no pgTAP:** `now()` não muda, então provar a recusa de material exige recuar `updated_at` com o trigger desligado pelo superusuário, como já se faz.
- **Formulário da 008:** os testes existentes de nova simulação passam sem mudança de verificação. É a prova de que a camada não afeta a criação.

## 10. Decisões e verificações

A T001 registra em `architecture.md`.

| ID | Decisão | Motivo |
| --- | --- | --- |
| D59 | Usuário ativo edita e exclui simulações; a tela edita por `update_simulation`, e os materiais só mudam na transação que gravou a simulação. **Substitui a D55.** | A edição precisa do `grant` nas colunas; a condição por `updated_at` impede trocar os materiais sem regravar a simulação. |
| D60 | Valores salvos são uma camada sobre os cadastros atuais, antes do mesmo cálculo. | Criação, edição e cópia usam uma só regra. |
| D61 | Sem mudança nos dados do cálculo, o resultado e a versão das regras salvos são mantidos. | Corrigir um texto não pode mudar números, nem com fórmula nova. |
| D62 | A comparação lê os `ids` do endereço; a seleção é estado da lista. | A comparação pode ser recarregada e compartilhada. |

| ID | Verificar | Se falhar |
| --- | --- | --- |
| P18 | O filtro com `!inner` devolve e conta cada simulação uma vez, também em `HEAD` e além do fim. | Coluna `material_type_ids uuid[]` com índice GIN, gravada pelas funções |
| P19 | A policy com `updated_at = now()` aceita as duas funções pelo PostgREST e recusa `insert` e `delete` diretos depois. | Marcar a transação com `set_config` local dentro das funções |

## 11. Riscos

- **Regressão no formulário da 008:** `simulate`, `snapshot` e o modelo da tela são alterados. A camada entra primeiro no domínio, com os testes da 008 rodando sem mudança.
- **Aviso sem mudança de cadastro:** alterar pesos pode mudar o tipo de maior peso, e a potência sugerida passa a diferir da salva. O aviso aparece mesmo sem alteração no cadastro. A sugestão continua útil, e nada muda sem confirmação.
- **Resultado gravado fora da tela:** um usuário ativo pode chamar o banco com contas próprias. Aceito na spec §10.
- **Lista larga:** são dez colunas com a seleção. Em telas médias, a tabela rola dentro da própria área.
- **Instalação existente:** a imagem nova exige `db migrate`. Sem ela, editar e excluir falham; consultar e criar continuam. O README avisa.
- **Projeto hospedado:** as migrations da 003 à 008 ainda não foram conferidas nele. A desta spec entra na mesma conferência manual.

## 12. Referências

- [Filtros em tabelas relacionadas no PostgREST](https://docs.postgrest.org/en/stable/references/api/resource_embedding.html)
- [Policies de RLS no PostgreSQL](https://www.postgresql.org/docs/17/sql-createpolicy.html)
- [`now()` na transação](https://www.postgresql.org/docs/17/functions-datetime.html#FUNCTIONS-DATETIME-CURRENT)
