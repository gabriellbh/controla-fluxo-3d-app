# Plano técnico — 003

O SQL e as assinaturas abaixo são projeto, não código aplicado.

## 1. Estrutura

```text
src/
├── app/
│   ├── ProtectedLayout.tsx        # altera: mantém a sessão, entrega o visual ao AppShell
│   ├── AppShell.tsx               # cria: menu, cabeçalho, área de conteúdo
│   ├── navigation.ts              # cria: as oito áreas (rótulo, caminho, ícone)
│   ├── DashboardPage.tsx          # cria: provisória, usa ConnectionPage
│   ├── UnderConstructionPage.tsx, NotFoundPage.tsx   # cria
│   ├── router.tsx, AppProviders.tsx, createQueryClient.ts   # altera
├── core/
│   ├── errors/                    # altera: CONFLICT e NOT_FOUND
│   ├── decimal.ts                 # cria: Decimal em texto e leitura pt-BR
│   └── records.ts                 # cria: RecordInfo e resolveMissedWrite
├── features/auth/presentation/ChangePasswordPage.tsx    # altera: usa PageHeader e o próprio Card
├── shared/
│   ├── lib/                       # format, listParams, useListParams, useMediaQuery, useRecordForm
│   └── ui/                        # page-header, data-table, pagination, empty-state, money-input,
│                                  # percent-input, duration-input, signed-amount, record-info,
│                                  # conflict-dialog, sheet, toaster; altera form-field e confirm-dialog
├── testing/sample/                # cria: cadastro de exemplo, só para testes
└── styles/index.css               # altera: tokens
supabase/
├── migrations/<timestamp>_create_record_tracking.sql
└── tests/05_record_tracking.test.sql
tests/e2e/harness/                 # página que monta o cadastro de exemplo pelo Vite
```

- `src/testing/` e `tests/` não são alcançados por `index.html`; por isso não entram no build.
- `core/` e `shared/` não importam o Supabase. O padrão de gravação é usado dentro do `data/` de cada feature.

## 2. Banco

Nenhuma tabela, view, `rpc` ou bucket de negócio. A migration cria só uma função de trigger.

```sql
create function private.track_record() returns trigger
language plpgsql security invoker set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    new.created_at := now();
    new.created_by := auth.uid();
    new.version := 1;
  else
    new.id := old.id;
    new.created_at := old.created_at;
    new.created_by := old.created_by;
    new.version := old.version + 1;
  end if;
  new.updated_at := now();
  new.updated_by := auth.uid();
  return new;
end;
$$;

revoke all on function private.track_record() from public, anon, authenticated;
```

O trigger executa sem `execute` para `authenticated`: o privilégio é conferido ao criar o trigger.

### Padrão das tabelas de cadastro

```sql
id uuid primary key default gen_random_uuid(),
version integer not null default 1,
created_at timestamptz not null default now(),
updated_at timestamptz not null default now(),
created_by uuid references public.profiles (id) on delete restrict,
updated_by uuid references public.profiles (id) on delete restrict

create trigger <tabela>_track before insert or update on public.<tabela>
  for each row execute function private.track_record();
```

- Substitui o `created_by not null` da 002 (§2). Nulo só ocorre fora de uma sessão de usuário, como em migration.
- Valores enviados pelo navegador para essas colunas são sobrescritos. RLS, `grant` e `is_active_user()` seguem a D27.
- Os nomes vêm por `creator:profiles!created_by(name)` e `editor:profiles!updated_by(name)`.
- Tabela filha, como itens de venda, não precisa de versão própria; vale a do registro pai.

### Gravação em várias tabelas (RN-003-03)

Uma função `rpc` por operação, `security invoker`, que recebe a versão esperada e bloqueia o pai com `for update`. Erros próprios: `CF001` para conflito e `CF002` para registro inexistente. A primeira função real nasce na spec que precisar dela.

| Role | Função `track_record` | Tabelas das próximas specs |
| --- | --- | --- |
| `anon` | Nenhum acesso | Nenhum acesso |
| `authenticated` | Só por trigger | `grant` e policy por operação |

## 3. Domínio e dados

```ts
// core/decimal.ts
type Decimal = string & { readonly __brand: 'Decimal' };      // '1234.50', com ponto
type ParseFailure = 'invalid' | 'decimal_separator' | 'too_many_decimals' | 'negative';
parseDecimal(text: string, options: { decimals: number; allowNegative?: boolean }):
  { ok: true; value: Decimal | null } | { ok: false; reason: ParseFailure }  // null: vazio
toInputText(value: Decimal | null, decimals: number): string  // '1234,50'

// core/records.ts
type RecordInfo = {
  id: string; version: number;
  createdAt: string; updatedAt: string;
  createdBy: string | null; updatedBy: string | null;         // nomes; null vira "Sistema"
};
resolveMissedWrite(exists: () => Promise<boolean>): Promise<never>  // CONFLICT ou NOT_FOUND
```

**Decimal:** não há `number` entre o campo, a entidade e o banco. As colunas `numeric` são lidas com conversão para texto na consulta (`coluna::text`), porque o JSON as entregaria como `number` (P10), e gravadas como texto. A aritmética é da 007.

**Alteração com versão**

1. `update(...).eq('id', id).eq('version', version).select(...).maybeSingle()`.
2. Uma linha devolvida: gravou.
3. Nenhuma linha: `resolveMissedWrite` lê o `id` de novo. Existe: `CONFLICT`. Não existe: `NOT_FOUND`.

Conta desativada também recebe zero linhas, por causa da RLS. Por isso o `QueryClient` passa a conferir o perfil depois de `NOT_FOUND`, além de `FORBIDDEN`; se o acesso acabou, vale o fluxo da 002.

**Exclusão:** por `id`, com `select`; zero linhas vira `NOT_FOUND`.

| Origem | Código | Mensagem |
| --- | --- | --- |
| Versão diferente, `CF001` | `CONFLICT` | "Outra pessoa alterou este registro." |
| Zero linhas, `CF002` | `NOT_FOUND` | "Registro não encontrado." |
| `23505`, `23503`, `42501`, rede | Já existentes | Inalteradas |

Cada formulário informa a qual campo pertence um `DUPLICATE`.

## 4. TanStack Query

- **Padrão global de mutation:** `networkMode: 'always'` e `retry: false`. No modo padrão, a gravação sem rede ficaria pausada em vez de falhar.
- **Padrão global de query:** `networkMode: 'always'` e uma nova tentativa só para `UNAVAILABLE`. As consultas de conta e conexão mantêm `retry: false`.
- **Chaves por feature:** `all`, `lists()`, `list(params)`, `details()` e `detail(id)`.
- **`staleTime`:** 30 s em listas; 0 em registro aberto para edição.
- **Depois de gravar:** atualiza `detail(id)` com a resposta e invalida `lists()`. Depois de excluir: remove o detalhe e invalida as listas.
- **Formulário aberto não é trocado por refetch.** Os valores e a versão são os da abertura, até salvar ou recarregar. Sem isso, um refetch traria a versão nova e o conflito passaria despercebido.
- Sem cache otimista (RN-003-04).

## 5. Navegação

| Caminho | Página | Proteção |
| --- | --- | --- |
| `/` | `DashboardPage` | `ProtectedLayout` |
| `/simulations`, `/products`, `/sales`, `/reports`, `/materials`, `/printers`, `/settings` | `UnderConstructionPage` | `ProtectedLayout` |
| `/account/password` | `ChangePasswordPage` | `ProtectedLayout` |
| `*` | `NotFoundPage` | `ProtectedLayout` |
| `/login` | `LoginPage` | Só sem sessão |

- `ProtectedLayout` equivale à policy `is_active_user()` e mantém `UnsavedChangesContext`, `accountSwitched`, a confirmação ao sair e `SessionExpiredDialog`.
- **AppShell:** a partir de 1024 px, menu fixo; abaixo, botão "Abrir menu" e gaveta (`Dialog` do Radix). A gaveta fecha ao navegar e devolve o foco ao botão. O menu usa `NavLink`, que marca `aria-current="page"`; `/` usa `end`.
- **PageHeader** recebe `title` e `action` e os publica no cabeçalho por portal. Assim o cabeçalho não some durante o carregamento ou erro da página. É o único `h1`. O título da aba é `<título> · Controla Fluxo 3D`.
- O nome do sistema deixa de ser `h1` e passa para o menu.
- "Pular para o conteúdo" é o primeiro item focável. Na troca de caminho, o foco vai a `main`; mudança só de filtros não move o foco.
- Páginas em lazy loading, com `Suspense` e `errorElement` dentro do shell. Tela com falha mantém o menu utilizável.
- O estado da gaveta é local; Zustand não é necessário.

## 6. Listagens

```ts
useListParams<F>(schema: ZodType<F>, options: { sorts: readonly string[]; defaultSort: string }): {
  filters: F; search: string; sort: string; page: number;
  setFilter; setSearch; setSort; setPage; clear;
  hasFilters: boolean;
}
type Page<T> = { items: T[]; total: number };
```

- **Endereço:** `?q=pla&sort=-name&page=2` mais os filtros. Valor padrão não aparece; `-` indica ordem decrescente. Só ordenações da lista permitida chegam ao banco.
- Página de 20 itens. A busca espera 300 ms e usa `replace`; os demais filtros criam entrada no histórico.
- **Servidor:** `.range()`, `count: 'exact'` e `id` como desempate da ordenação, para nenhum item se repetir ou sumir entre páginas. `%`, `_` e `\` digitados na busca são escapados.
- **Página além do fim:** o total é consultado, e a tela vai à última página (P11).
- **Totais** vêm de view ou `rpc` da spec dona, com os mesmos filtros; nunca são somados na página.
- **DataTable:** `@tanstack/react-table` com ordenação, filtro e paginação manuais. Cabeçalho ordenável é botão com `aria-sort` na coluna. Abaixo de 768 px, renderiza cartões com rótulo e valor.
- Os quatro estados ficam no `DataTable`. Dados anteriores permanecem na troca de página, com `aria-busy`.

## 7. Formulários e avisos

```ts
useRecordForm<V, R>(options: {
  schema; defaultValues; save: (values) => Promise<R>;
  fieldByCode?: Partial<Record<AppErrorCode, keyof V>>;
  successMessage: string; onSaved?: (record: R) => void;
}): { form; submit; isSaving; failure; conflict; dismissConflict }
```

- **Ordem ao salvar:** trava → gravação → resposta → `reset` com o salvo → aviso → `onSaved`.
- A trava é uma `ref`, pois `isPending` só muda no próximo render e deixaria passar um segundo Enter.
- `onSaved` só roda depois que o formulário deixou de estar alterado; do contrário, a navegação dispararia o aviso de saída.
- Erro de campo recebe foco; erro geral vai para `role="alert"` no topo, também com foco.
- `FormField` ganha `required` e `hint`. O obrigatório aparece como "(obrigatório)" e `aria-required`.
- `ConfirmDialog` ganha estado de andamento e não fecha enquanto grava. O título traz o nome do registro; a descrição, a consequência.
- **Máscara:** o formulário guarda texto pt-BR sem milhares (`1234,50`), e o schema Zod o converte em `Decimal`. A exibição `R$ 1.234,50` aparece só sem foco. O valor inicial usa `toInputText`, para sair do campo sem mudar nada não marcar alteração. Texto inválido permanece como foi digitado.
- Campos numéricos usam `inputMode="decimal"`; o tempo, `inputMode="numeric"` dentro de `fieldset` com `legend`.
- **Avisos:** `sonner`, com região anunciada por leitor de tela. Só para sucesso; erro nunca aparece só em aviso temporário.

**CSP:** a política atual tem `style-src 'self'`, e o `sonner` já injetou `<style>` em tempo de execução. Ele só fica se funcionar na imagem sem violação (P9). Caso contrário, usa-se o `Toast` do `radix-ui`, já instalado. A política não é afrouxada.

`ChangePasswordPage` mantém o próprio formulário e a mensagem "Senha alterada."; muda só o cabeçalho e o cartão.

## 8. Formatos e aparência

- `Intl.NumberFormat` e `Intl.DateTimeFormat` em `pt-BR`. O decimal é passado como texto, sem conversão para `number`. Arredonda meio para cima em módulo.
- `formatMoney`, `formatCostPerGram`, `formatPercent` (recebe `12.5`), `formatWeight`, `formatEnergy`, `formatDuration` (minutos inteiros) e `formatDate`. `null` vira `—`.
- `SignedAmount` mostra ícone, sinal e o texto "Lucro" ou "Prejuízo", além da cor.
- **Tokens:** cor de destaque, sucesso, menu e gráfico, todos no tema claro. `--input` passa a ter contraste 3:1 com o fundo; hoje é quase branco.
- **Texto como texto:** `dangerouslySetInnerHTML` é proibido por regra do ESLint.

**Dependências novas:** `@tanstack/react-table` e `sonner` (condicionado à P9). `date-fns`, `recharts` e Zustand não são instalados.

## 9. Testes

| Tipo | Cobertura |
| --- | --- |
| Unitário | Leitura e formatos, inclusive valores grandes, zero, vazio e virada de dia no fuso; parâmetros da URL; erros; `resolveMissedWrite` |
| Integração (MSW) | Shell, foco, 404, estados da lista, formulário, envio duplo, conflito, exclusão durante a edição, falha de rede e HTML digitado |
| Banco (pgTAP) | Autoria e datas forjadas, versão antiga, inserção sem usuário, conta desativada e `anon` negados |
| E2E | Oito áreas em desktop e 360 px, filtro após atualizar, cadastro só por teclado, duas sessões em conflito e gravação sem rede |
| Docker | Aviso e gaveta na imagem, sem violação da CSP |

- **Cadastro de exemplo:** `src/testing/sample/` tem lista e formulário com as mesmas peças das próximas specs. No E2E, `tests/e2e/harness/index.html` o monta pelo Vite de desenvolvimento.
- O conflito é provado em duas partes: o banco real, por pgTAP, e a tela, com servidor simulado em memória compartilhado por dois contextos. A junção real fica para a 004.
- **Testes que mudam, sem perder critério:**
  - `App.test.tsx`: `h1`, ordem do foco até "Tentar novamente";
  - `connection.spec.ts`, `auth.spec.ts` e `container.test.ts`: `/products` e `/sales` mostram a própria área, e o status fica em `/`;
  - `auth.spec.ts`: ordem do foco até o menu do usuário;
  - `account.test.tsx`: revisar os títulos de "Trocar senha".
- `tests/setup.ts` recebe um substituto de `matchMedia`, ausente no jsdom.

## 10. Pendências técnicas

| ID | Verificar | Se falhar |
| --- | --- | --- |
| P9 | `sonner` e a gaveta na imagem, com a CSP atual. O bloqueio de rolagem do Radix também injeta `<style>`. | Toast do `radix-ui`; bloqueio de rolagem por classe própria |
| P10 | `coluna::text` devolve o decimal exato pelo PostgREST e tem tipo correto no `supabase-js`. A documentação não pôde ser consultada no planejamento. | View com `security_invoker` que entregue texto |
| P11 | Resposta do PostgREST a página além do fim: código `PGRST103` ou lista vazia. | Tratar as duas formas |
| P12 | Como a importação da 014 preservará datas e autoria com o trigger ativo. | Resolver na 014, que pode alterar `track_record` por nova migration |

P9 a P11 são resolvidas nesta spec; P12 fica registrada para a 014, junto com a RN-014-07 (autor como texto).

## 11. Decisões

A T001 as registra em `architecture.md`.

| ID | Decisão |
| --- | --- |
| D31 | Autoria, datas e versão definidas por trigger; valores do navegador são ignorados. |
| D32 | Edição simultânea detectada por `version` inteira. |
| D33 | `created_by` e `updated_by` aceitam nulo, exibido como "Sistema". Altera o padrão da 002. |
| D34 | Decimais trafegam como texto; nunca `number`. |
| D35 | Mutations com `networkMode: 'always'`, sem repetição automática nem cache otimista. |
| D36 | A CSP não é afrouxada por biblioteca de interface. |

## 12. Riscos

- **Componentes sem uso real:** a 003 cria peças antes do primeiro cadastro. Mitigação: só o que a spec exige, exercitado pelo cadastro de exemplo; a 004 pode ajustar.
- **Regressão no login:** o `ProtectedLayout` concentra sessão e visual. A T005 separa os dois sem alterar a lógica de sessão, com os testes da 002 passando.
- **Instalação existente:** a imagem nova traz uma migration; sem `db migrate`, a 003 ainda funciona, mas a 004 dependerá dela.

## 13. Referências

- [Modo de rede do TanStack Query](https://tanstack.com/query/v5/docs/framework/react/guides/network-mode)
- [`sonner` e CSP](https://github.com/emilkowalski/sonner/issues/394): fechado como corrigido, sem confirmar o uso com CSP estrita
