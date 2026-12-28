# Plano técnico — 014

O SQL e as assinaturas abaixo são projeto, não código aplicado. Requisitos em [`spec.md`](spec.md).

## 1. Ideia central

Exportação e importação passam por uma **área de transferência** privada no banco, dividida em partes pequenas:

```text
Exportar:  banco grava as partes em um só comando ─► navegador lê as partes ─► monta e baixa o arquivo
Importar:  navegador valida ─► envia as partes ─► banco ensaia e desfaz ─► confirmação ─► banco aplica
```

- Nenhuma requisição carrega o arquivo inteiro, e a memória do banco processa uma parte por vez.
- Nada do sistema muda antes da confirmação. O ensaio usa a mesma função da importação real, então valida com as regras verdadeiras do banco.
- A lista de tabelas é fixa no banco; a de colunas vem do catálogo. Uma coluna nova entra sozinha, e um teste obriga a rever a versão do arquivo.

`backup` não depende de outra feature. `dashboard` depende de `backup` (D76).

## 2. Estrutura

```text
src/
├── app/router.tsx                           # altera: /settings/backup
├── core/errors/{AppError,errorMapper}.ts    # altera: STALE_DATA (CF003) e INVALID_BACKUP (CF004)
├── features/backup/
│   ├── domain/
│   │   ├── entities.ts, BackupRepository.ts
│   │   ├── tables.ts                        # tipos, ordem, rótulos de registro, vínculos e unicidade
│   │   ├── envelope.ts                      # cabeçalho, integridade e recusas
│   │   ├── convert.ts                       # versões antigas → atual
│   │   ├── validate.ts                      # repetidos, vínculos, unicidade e contagens
│   │   ├── parts.ts                         # divide em partes
│   │   └── reminder.ts                      # 7 dias
│   ├── data/                                # backupSchema (Zod), backupMapper, backupDatasource, backupRepository
│   └── presentation/
│       ├── backupKeys.ts, useBackup.ts, useExportBackup.ts, useImportBackup.ts
│       ├── BackupPage.tsx, ExportSection.tsx, LastExport.tsx
│       ├── ImportSection.tsx, BackupComparison.tsx, BackupProblems.tsx, ConfirmImport.tsx
│       └── BackupReminder.tsx
├── features/channels/presentation/SettingsNav.tsx   # altera: link Backup
├── features/dashboard/presentation/DashboardPage.tsx # altera: BackupReminder
├── shared/lib/download.ts                   # criado pela 013 (T004); ver §9
└── testing/backup/                          # fixtures e MSW, fora da imagem

supabase/migrations/<timestamp>_create_backup_export.sql     # T001
supabase/migrations/<timestamp>_create_backup_import.sql     # T002
supabase/migrations/<timestamp>_report_backup_problems.sql   # T003
supabase/tests/18_backup.test.sql            # segue o último número usado
tests/e2e/backup.spec.ts, tests/docker/backup.test.ts
```

## 3. Banco

### 3.1 Tabelas

```sql
-- Registro das exportações (RF-014-04). Gravado só por finish_backup_export.
create table public.backup_exports (
  id uuid primary key default gen_random_uuid(),
  exported_at timestamptz not null default now(),
  exported_by uuid not null references public.profiles (id) on delete restrict
);
create index backup_exports_recent_idx on public.backup_exports (exported_at desc);

-- Área de transferência: fora do schema public, da API e do pg_dump do README.
create table private.backup_transfers (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('export', 'import')),
  owner_id uuid not null,
  created_at timestamptz not null default now()
);
create table private.backup_parts (
  transfer_id uuid not null references private.backup_transfers (id) on delete cascade,
  table_name text not null,
  position integer not null check (position >= 1),
  rows jsonb not null check (jsonb_typeof(rows) = 'array'),
  bytes integer not null,
  primary key (transfer_id, table_name, position)
);
```

| Objeto | `authenticated` | `anon` |
| --- | --- | --- |
| `public.backup_exports` | `select`, com RLS por `private.is_active_user()` | Nada |
| `private.backup_transfers`, `private.backup_parts` | Nada; RLS ligada sem policy | Nada |

`backup_exports` não leva o padrão das tabelas de cadastro: é um registro que não se edita.

### 3.2 Tabelas do backup

`private.backup_tables()` devolve nome e ordem, fixos no código:

1. `material_types`
2. `printers`
3. `printer_material_powers`
4. `filament_rolls`
5. `app_settings`
6. `sales_channels`
7. `product_categories`
8. `simulations`
9. `simulation_materials`
10. `products`
11. `product_materials`
12. `product_cost_history`
13. `sales`
14. `sale_items`

O arquivo leva ainda `profiles`, com `id` e `name`, só dos autores citados (`created_by`, `updated_by`, `changed_by`).

`private.backup_columns(table)` lê do catálogo as colunas não geradas. Todo SQL dinâmico usa `%I` com nomes vindos dessas duas funções, **nunca** do arquivo.

### 3.3 Funções

Todas em `public`, `security definer`, com `search_path = ''`, checagem de `private.is_active_user()` na primeira linha (`42501`), `execute` revogado de `public` e `anon` e concedido a `authenticated`.

**Por que `definer`:** a importação grava autoria, datas, número de venda e histórico de custos, que ninguém pode gravar diretamente (D31, D65, D72). A transferência é sempre filtrada por `owner_id = auth.uid()`; a de outra pessoa responde `CF002`.

| Função | Faz | Devolve |
| --- | --- | --- |
| `begin_backup_export()` | Limpa transferências antigas e grava as partes | `id`, `exported_at`, contagens e lista de partes |
| `read_backup_part(p_id, p_table, p_position)` | Lê uma parte | `jsonb` |
| `finish_backup_export(p_id)` | Registra a exportação e apaga a transferência | — |
| `begin_backup_import()` | Limpa as antigas e abre uma nova | `id` |
| `add_backup_part(p_id, p_table, p_position, p_rows)` | Guarda uma parte; recusa tabela fora da lista, parte acima de 2 MB ou total acima de 50 MB | — |
| `check_backup_import(p_id, p_counts)` | Ensaia e desfaz | Problemas, contagens atuais, impressão digital e produtos sem foto |
| `apply_backup_import(p_id, p_counts, p_fingerprint)` | Aplica e apaga a transferência | Contagens restauradas e produtos sem foto |
| `discard_backup(p_id)` | Apaga a transferência | — |

`begin_backup_export`, `check_backup_import` e `apply_backup_import` levam `set statement_timeout = '55s'`. O papel `authenticated` tem 8 s por padrão, e o limite da API é [60 s](https://supabase.com/docs/guides/database/postgres/timeouts). O PostgREST aplica o valor da função [à transação inteira](https://docs.postgrest.org/en/stable/references/transactions.html) (P32).

### 3.4 Exportação

- **Um só momento:** um único `insert … select … union all` cobre todas as tabelas. Um comando vê um só instante; vários comandos em `read committed`, não.
- **Partes** de até 500 linhas, em ordem de chave.
- **Decimais:** `to_jsonb(linha)`, sem colunas geradas, com todo valor numérico convertido em texto (`valor #>> '{}'`). O `jsonb` guarda `numeric` exato, e o JavaScript nunca vê um `number`.

### 3.5 Importação

`private.restore_backup(p_id, p_counts, p_dry_run)` é a única que escreve; `check` e `apply` a chamam.

1. `set local lock_timeout = '10s'` e `lock table … in share row exclusive mode` nas 14 tabelas, em um só comando. Leituras continuam; gravações esperam.
2. No `apply`, compara a impressão digital. Diferente → `CF003`.
3. Guarda o maior `version` atual de cada tabela.
4. Desliga por nome os gatilhos `*_track` das nove tabelas que os têm (`material_types`, `printers`, `filament_rolls`, `app_settings`, `sales_channels`, `product_categories`, `simulations`, `products` e `sales`) e `material_types_stamp_cost`. `printer_material_powers_check` e os demais continuam ligados.
5. Grava os autores que faltam em `profiles`, com `on conflict do nothing`: `disabled` se o `id` tem login, senão `deleted`.
6. Apaga na ordem inversa, sempre com `where true` (o `safeupdate` recusa `delete` sem condição).
7. Insere parte a parte, com `jsonb_populate_recordset`, lista de colunas do catálogo e `overriding system value` em `sales`:
   - as chaves de cada linha devem ser exatamente as colunas esperadas;
   - `version = greatest(versão do arquivo, maior versão atual) + 1`;
   - `products.photo_id` vira nulo quando `<photo_id>/full.jpg` não existe em `storage.objects`.
8. Confere o que as funções de gravação garantem e os `check` não: soma dos itens igual à venda; simulação com material; produto com materiais, peso e custos coerentes (`write_product_materials`); exatamente uma linha em `app_settings`; contagens iguais às declaradas.
9. Religa os gatilhos.
10. **Ensaio:** lança uma exceção interna, capturada pela própria função, que desfaz tudo desde o passo 4. **Real:** ajusta a sequência com `setval(greatest(último valor, maior número))`. `setval` não se desfaz e por isso só roda no fim.

**Problemas (RF-014-11):** se uma parte falhar no ensaio, a tabela é refeita linha a linha, cada uma em seu bloco, reunindo tabela, `id` e nome da restrição, até 50. Para na primeira tabela com problema, porque as seguintes falhariam por vínculo. Só o nome da restrição sai do banco; a tela traduz.

**Impressão digital:** `md5` de `id`, `version` e `updated_at` dessas nove tabelas, em ordem, mais a contagem de `product_cost_history`. As tabelas filhas mudam junto com a versão do pai.

**Gatilhos:** `alter table … disable trigger` é transacional, exige ser dono da tabela e pede o mesmo [bloqueio do passo 1](https://www.postgresql.org/docs/17/sql-altertable.html). Qualquer falha os devolve ligados. Os gatilhos internos de FK não são tocados.

## 4. Domínio

```ts
type TableName = 'material_types' | 'printers' | /* … */ 'sale_items';
type BackupRow = Readonly<Record<string, unknown>>;
type BackupData = { profiles: Author[] } & Record<TableName, BackupRow[]>;
type BackupFile = { system: 'controla-fluxo-3d'; formatVersion: number; exportedAt: string;
  counts: Counts; sha256: string; data: BackupData };
type Counts = Record<TableName, number>;

type Refusal = 'too_large' | 'not_json' | 'other_system' | 'newer_version' | 'integrity' | 'invalid_data';
type Problem = { table: TableName | 'profiles'; id?: string; label?: string; field?: string; reason: ProblemReason };
type Validated = { ok: true; file: BackupFile } | { ok: false; refusal: Refusal; problems: Problem[]; hidden: number };

canonicalText(file: Omit<BackupFile, 'sha256'>): string   // JSON.stringify em ordem fixa de campos
convert(version: number, data: unknown, steps = STEPS): unknown
validateData(data: BackupData, counts: Counts): Problem[]
splitParts(rows: BackupRow[], limits = { rows: 500, bytes: 1_000_000 }): BackupRow[][]
reminder(last: Date | null, hasData: boolean, now: Date): { days: number } | 'never' | null

interface BackupRepository {
  lastExport(): Promise<{ at: Date; by: string } | null>;
  export(onProgress, signal): Promise<BackupFile>;
  registerExport(transferId): Promise<void>;
  check(file: BackupFile, onProgress, signal): Promise<ImportCheck>;
  apply(check: ReadyImport): Promise<ImportResult>;
  discard(transferId): Promise<void>;
}
```

- **Ordem da validação:** tamanho → JSON → sistema → versão → integridade → conversão → esquema Zod → `validateData` → ensaio no banco. Integridade antes da conversão, sobre o conteúdo original.
- **SHA-256** por `crypto.subtle`, chamado em `data/`. Ele só existe em contexto seguro.
- `STEPS` nasce vazio; os testes passam uma etapa simulada (CA-014-06).
- Nomes de campo e de registro do arquivo são exibidos só como texto do React.

## 5. Dados e erros

- **Esquema Zod** por tabela, estrito (campo desconhecido é problema), ligado aos tipos `Row` de `database.types.ts`, para que uma coluna nova quebre o `typecheck`. Números são texto decimal; `uuid`, data e instante têm formato conferido.
- **Exportar:** `begin` → lê as partes em sequência → confere contagens → calcula a integridade → baixa → `finish`. Se só o `finish` falhar, o arquivo já está pronto: a tela informa que o backup foi gerado, mas a data não foi registrada.
- **Importar:** ao cancelar, trocar de arquivo ou sair, chama `discard`; a limpeza da RN-014-19 cobre o que falhar.

| Situação | Código | Tratamento |
| --- | --- | --- |
| Dados mudaram | `CF003` | `STALE_DATA`: novo `check` e nova confirmação |
| Conteúdo recusado no `apply` ou `add` | `CF004`, `23xxx`, `22xxx` | `INVALID_BACKUP`: "Nenhum dado foi alterado" |
| Transferência inexistente | `CF002` | Validar o arquivo de novo |
| Tempo esgotado ou bloqueio | `57014`, `55P03`, `40P01` | "Nenhum dado foi alterado" e nova tentativa |
| Sem rede ou 5xx no `apply` | `UNAVAILABLE` | Resultado desconhecido: mensagem própria da spec §5 |
| Sem permissão ou sessão | `42501`, 401 | O tratamento existente |

Os códigos `23xxx` são traduzidos no repositório do backup, sem mudar o mapeamento geral.

## 6. TanStack Query

| Consulta | Chave | `staleTime` |
| --- | --- | --- |
| Última exportação | `['backup', 'last-export']` | 0 |

- Exportar, validar e aplicar são `useMutation`, sem repetição automática (D35).
- Após `finish`: invalida `['backup']`.
- Após `apply`: remove do cache todas as consultas, menos as de autenticação. Também vale quando o resultado é desconhecido.
- Outras pessoas veem os dados novos na próxima releitura; formulários abertos recebem conflito (RN-014-15).

## 7. Rota e telas

- `/settings/backup` em lazy loading, sob `ProtectedLayout`, com `pageError`. A proteção equivalente no banco são a RLS e a checagem em cada função. Sem parâmetros no endereço: o arquivo não pode ser retomado por link.
- **`BackupPage`:** `PageHeader`, `SettingsNav` e as duas áreas.
- **`useImportBackup`:** estados `idle → validating → refused | ready → applying → done | failed | unknown`. `STALE_DATA` volta a `ready` com o aviso, e a palavra digitada é apagada.
- **`BackupComparison`:** tabela simples com cabeçalhos; não usa `DataTable`, porque não há paginação.
- **`ConfirmImport`:** `Dialog` próprio com o campo. O botão só habilita com `SUBSTITUIR` exato, sem espaços nas pontas. O `ConfirmDialog` não muda.
- **"Exportar dados atuais"** usa o mesmo `useExportBackup`. `begin_backup_export` só apaga transferências de exportação da pessoa, para não derrubar a validação em curso.
- **Saída durante a importação:** `UnsavedChangesGuard` ativo em `validating` e `applying`.
- **`BackupReminder`:** recebe `hasData` do Dashboard, a partir de `isNewInstallation`. Carregando, com erro ou sem lembrete, não mostra nada.
- **Contexto não seguro:** `window.isSecureContext` falso desabilita as duas áreas com a mensagem da spec.

## 8. Testes

| Tipo | Cobertura |
| --- | --- |
| Unitário | Integridade com campo, ordem e valor alterados; cada recusa; conversão simulada e versão futura; campo ausente, desconhecido e de tipo errado; repetidos; cada vínculo; unicidade sem diferenciar maiúsculas e só entre ativos; contagem divergente; corte em 50; divisão por linhas e por tamanho; lembrete no limite de 7 dias |
| Integração (MSW) | Todos os estados da spec §5; nome do arquivo; nenhum download com falha; palavra errada; dados alterados; resultado desconhecido; cache removido; lembrete no Dashboard |
| Banco (pgTAP) | Ida e volta com todas as tabelas idênticas, exceto `version`; cada problema da §3.5; ensaio sem efeito; falha no meio; gatilhos ligados depois de sucesso, falha e ensaio; autores; sequência; fotos; impressão digital; `anon`, conta desativada e transferência alheia em cada função; tabela e coluna fora da lista |
| Banco, proteção permanente | Toda tabela de `public` está no backup ou em uma lista explícita de exceções (`profiles`, `backup_exports`); a lista de colunas é igual à registrada para a versão 1 |
| E2E (Playwright) | Exportar, alterar, importar e conferir; teclado e 360 px |
| Docker, com Supabase local | CA-014-01, CA-014-02, CA-014-09, CA-014-10 (gravação concorrente), CA-014-11 e CA-014-13; 50 MB; CSP |
| Manual, pelo usuário | Exportar e importar em um projeto hospedado de teste (P33) |

## 9. Relação com a 013

A 013 está em andamento e cria `shared/lib/download.ts` (T004) e a verificação P29, do download por `Blob`. **A 014 deve começar depois que a 013 for integrada à `main`.** Não há dependência de regra: se a ordem mudar, a T005 cria o `download.ts` com a mesma assinatura. As funções de relatório só leem e não afetam a importação.

## 10. Decisões e verificações

Registradas em [`architecture.md`](../../../project/architecture.md): D83 a D90 e P31 a P34. P12 é resolvida na T002.

| ID | Verificar | Se falhar |
| --- | --- | --- |
| P31 | `disable trigger` e `lock table` funcionam em função `definer` chamada pelo PostgREST, e o ensaio os desfaz. | Os gatilhos ganham uma condição lida de tabela privada, que só a importação grava |
| P32 | Com 50 MB, cada chamada termina em até 55 s. | Levar ao usuário: limite menor ou outra solução |
| P33 | O mesmo em projeto hospedado, no plano gratuito. | Igual à P32 |
| P34 | `user list`, `user enable` e `user delete` convivem com os perfis criados pela importação. | Ajustar o CLI nesta spec |

## 11. Riscos

- **Tempo e memória no plano gratuito:** o local é mais rápido que o hospedado. A T001 mede cedo, e a P33 confirma antes de arquivar.
- **Arquivo editado:** qualquer usuário ativo pode importar histórico de custos adulterado, com integridade refeita (RN-014-18). É consequência de D4 e da importação aberta a todos; a D86 registra a exceção à D65.
- **Função poderosa:** mitigada por lista fixa de tabelas, nomes só do catálogo, checagem de conta ativa e testes de acesso negado.
- **Gravações em espera:** por até 55 s durante o ensaio e a importação. Uma gravação pode falhar pelo limite de 8 s; a tela dela mostra erro, sem perda silenciosa.
- **Recarga do PostgREST:** no Supabase, `alter table` pode disparar a releitura do schema. Conferir na P33 que outras telas não falham.
- **Migrations futuras:** mudar uma tabela do backup exige nova versão do arquivo e uma etapa em `STEPS`. O teste permanente falha se isso for esquecido.
- **Espaço:** uma transferência ocupa temporariamente até o tamanho do arquivo no banco, que tem 500 MB no plano gratuito.
