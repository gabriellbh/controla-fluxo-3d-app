# Plano técnico — 002

O SQL e as assinaturas abaixo são projeto, não código aplicado.

## 1. Estrutura

```text
cli/src/
├── main.ts                      # altera: opções com valor
├── commands/types.ts, help.ts   # altera
├── commands/user/               # create, list, resetPassword, disable, enable, delete
└── lib/                         # args, prompt, password, accounts, accountErrors
config/accountRules.ts           # regras de e-mail, nome e senha, usadas por CLI e web
src/
├── app/                         # altera: App, AppProviders, router; cria ProtectedLayout
├── core/errors/                 # altera: novos códigos
├── features/auth/
│   ├── domain/                  # entities, AuthRepository, use-cases, safeRedirect
│   ├── data/                    # authDatasource, profileMapper, authRepository
│   └── presentation/            # LoginPage, ChangePasswordPage, UserMenu,
│                                # SessionExpiredDialog, SessionProvider, hooks, schemas
├── features/connection/         # altera: aviso reutilizável no login
├── infrastructure/supabase/     # altera: client.ts, database.types.ts (gerado)
└── shared/ui/                   # input, label, dialog, dropdown-menu, PasswordInput, ConfirmDialog
supabase/
├── config.jsonc                 # altera: regras de senha
├── migrations/<timestamp>_create_profiles.sql
└── tests/                       # 03_profiles, 04_shared_access; altera 02_security_guard
```

`config/accountRules.ts` é código puro, como o `runtimeConfig.ts`: evita que CLI e web divirjam.

## 2. Banco

### Tabela `public.profiles`

| Coluna | Tipo | Regra |
| --- | --- | --- |
| `id` | `uuid` | PK; mesmo valor de `auth.users.id`, **sem FK** |
| `name` | `text` | `not null`; `check (name = btrim(name) and char_length(name) between 1 and 100)` |
| `status` | `text` | `not null default 'active'`; `check` em `active`, `disabled`, `deleted` |
| `created_at` | `timestamptz` | `not null default now()` |
| `updated_at` | `timestamptz` | `not null default now()`; atualizado pelo CLI |

- **Sem FK:** `cascade` apagaria o autor, e `restrict` impediria excluir o login. O perfil de conta excluída permanece com `status = 'deleted'` (RN-002-07).
- O e-mail não é copiado. O Supabase Auth o normaliza e garante a unicidade (RN-002-01).
- A PK basta como índice.

### Função `private.is_active_user()`

```sql
create function private.is_active_user() returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles p
    join auth.users u on u.id = p.id
    where p.id = (select auth.uid()) and p.status = 'active'
  );
$$;
```

- **Por que `security definer`:** consulta `auth.users`, que `authenticated` não lê, e evita recursão na policy de `profiles`. Não recebe parâmetro e só responde sobre quem chama.
- O `join` cobre login removido pelo painel do Supabase e perfil restaurado de backup.
- O schema `private` não é exposto pela API. `authenticated` recebe `usage` no schema e `execute` na função; `public` e `anon`, nada.

### Permissões de `profiles`

| Role | select | insert | update | delete |
| --- | --- | --- | --- | --- |
| `anon` | — | — | — | — |
| `authenticated` | `grant` + policy `using ((select private.is_active_user()))` | — | — | — |
| `service_role` (CLI) | `grant` | `grant` | `grant` | — |

RLS ativa. `service_role` ignora RLS, mas precisa do `grant`, dado de forma explícita.

### Padrão para as próximas specs

- Toda policy de tabela compartilhada usa `(select private.is_active_user())`; em `update`, em `using` e em `with check`.
- Autoria: `created_by uuid not null default auth.uid() references public.profiles (id) on delete restrict`.

**Ordem da migration única:** schema `private` → tabela → função → RLS, grants e policy. Não há `rpc`, view, bucket nem dado inicial.

**Proteção permanente:** o `02_security_guard` passa a detectar função `security definer` em `public` ou `private` sem `search_path` vazio ou executável por `anon`.

### Configuração do Auth

| Regra | Local (`config.jsonc`) | Hospedado (painel) |
| --- | --- | --- |
| Mínimo de 10 caracteres | `minimum_password_length: 10` | Manual, pelo README |
| Exigir senha atual | `require_current_password: true` | Manual, pelo README |
| Cadastro público e anônimo | Já desativados | Já exigidos na 001 |

O navegador fala direto com o Auth. Sem os ajustes no painel, quem está conectado poderia contornar as duas primeiras regras fora da tela.

## 3. CLI

### Interpretador

- `Command` passa a declarar opções booleanas e com valor. `CommandContext` recebe `options`, leitura de senha e confirmação, todas substituíveis nos testes.
- Usa `parseArgs` de `node:util`, em modo estrito. `db migrate`, `doctor` e `help` mantêm o comportamento.
- `--password`, com ou sem `=valor`, é recusado antes da análise, e a mensagem não repete o valor. Erros de análise também não repetem argumentos.
- Argumento extra, opção repetida ou opção sem valor: código 2.

### Senha

- `--generate-password` e `--password-stdin` são excludentes.
- Sem opção e sem terminal interativo: código 2, sugerindo as duas. Nunca espera para sempre.
- O modo oculto restaura o terminal ao terminar, em erro e em Ctrl+C (código 130).
- A senha gerada tem 20 caracteres, com `crypto.randomInt`, sem caracteres ambíguos.
- Automação: `printf '%s' "$SENHA" | docker compose run --rm -T cli user create … --password-stdin`.

### Comandos

Exigem `SUPABASE_URL` e `SUPABASE_SECRET_KEY`. O client usa `persistSession: false`, `autoRefreshToken: false` e tempo limite de 10 segundos.

| Comando | Passos |
| --- | --- |
| `create` | Valida → `createUser` com `email_confirm: true` e o nome em `user_metadata` → insere o perfil. Se o perfil falhar, exclui o login criado. Se isso também falhar, informa o e-mail e manda rodar `user delete`. |
| `list` | Percorre todas as páginas do Auth e combina com os perfis. |
| `reset-password` | Localiza → `updateUserById` com a senha. Não reativa conta desativada. |
| `disable` | Confere a última conta → perfil `disabled` → bloqueio no Auth (`ban_duration: '876000h'`). |
| `enable` | Remove o bloqueio (`'none'`) → perfil `active`. Sem perfil, cria um com o nome do `user_metadata`; sem nome, usa o e-mail. |
| `delete` | Confere a última conta → confirma → perfil `deleted` → exclui o login. |

- **Ordem:** ao bloquear, o banco vem primeiro; ao liberar, por último. Uma falha no meio sempre deixa a conta sem acesso, e a mensagem manda repetir o comando.
- **Repetição:** desativar conta já desativada, ou ativar conta já ativa, conclui com código 0. `enable` recusa perfil `deleted` e manda concluir a exclusão.
- **Busca por e-mail:** percorre as páginas e compara em minúsculas; não há filtro exato documentado.
- **Conta ativa** é login existente com perfil `active`. Perfis sem login não contam para a última conta. Dois comandos simultâneos podem burlar essa conferência; risco aceito, pois é um aviso ao administrador.
- `user_metadata` guarda só um nome de exibição e nunca define permissão.
- Datas em `America/Sao_Paulo`. Caracteres de controle são removidos ao listar.

### Erros

| Origem | Mensagem | Código |
| --- | --- | --- |
| Validação local | A do campo | 2 |
| `email_exists` | "Já existe uma conta com este e-mail. Nada foi alterado." | 1 |
| Conta não encontrada | "Não existe conta com este e-mail." | 1 |
| `weak_password` | "O Supabase recusou a senha por ser fraca." | 1 |
| 401 ou 403 | "Credencial administrativa inválida. Confira SUPABASE_SECRET_KEY." | 1 |
| Rede, tempo esgotado, 5xx | "Supabase indisponível. Confira SUPABASE_URL e se o projeto está pausado." | 1 |
| Tabela ausente (`PGRST205`, `42P01`) | "Banco desatualizado. Execute db migrate." | 1 |
| Confirmação recusada | "Operação cancelada. Nada foi alterado." | 1 |

`create` consulta a tabela antes de criar o login, para não depender da compensação quando o banco está desatualizado.

## 4. Domínio e dados do web

```ts
type CurrentUser = { id: string; name: string; email: string };
type AuthEvent = 'signed_in' | 'signed_out' | 'refreshed';

interface AuthRepository {
  getSessionUser(): Promise<{ id: string; email: string } | null>;
  getCurrentUser(): Promise<CurrentUser | null>; // null: acesso removido
  signIn(email: string, password: string): Promise<void>;
  signOut(): Promise<void>;
  changePassword(current: string, next: string): Promise<void>;
  onChange(listener: (event: AuthEvent) => void): () => void;
}

safeRedirect(target: string | null): string // caminho interno ou '/'
```

- Só `data/` usa o client. O DTO é `Pick<Tables<'profiles'>, 'id' | 'name'>`; o mapper junta o e-mail da sessão.
- `signIn` confere o perfil depois do Auth. Sem perfil ativo, encerra a sessão e devolve o erro genérico.
- `signOut` usa `scope: 'local'`. O client recebe `storageKey` próprio; se a rede falhar, a sessão local é removida mesmo assim.
- `changePassword` envia `password` e `current_password` em `updateUser`.
- `safeRedirect` recusa outra origem, `//`, `/\` e `/login`.

**Novos códigos de `AppError`:** `INVALID_CREDENTIALS`, `RATE_LIMITED`, `WEAK_PASSWORD`, `SAME_PASSWORD`, `WRONG_CURRENT_PASSWORD` e `SESSION_EXPIRED`. `invalid_credentials`, `user_banned` e `email_not_confirmed` viram o mesmo `INVALID_CREDENTIALS` (RN-002-05).

## 5. Sessão no web

| Estado | Quando | Tela |
| --- | --- | --- |
| `loading` | Início | Skeleton |
| `signed_out` | Sem sessão ao abrir, ou saída voluntária | Login |
| `signed_in` | Sessão válida e perfil ativo | Conteúdo |
| `expired` | A sessão acaba durante o uso, sem saída voluntária | Conteúdo montado e coberto pelo diálogo |
| `revoked` | Perfil não retornado | Limpa tudo e vai ao login com aviso |

- `SessionProvider` guarda o estado em React Context. O Supabase Auth continua dono da sessão; não é preciso Zustand.
- O callback de `onAuthStateChange` não chama o client de forma síncrona, para evitar travamento da biblioteca.
- **Saída voluntária:** é avisada às outras abas por `BroadcastChannel`. Sem isso, elas a confundiriam com expiração.
- **Mesma conta no diálogo:** `invalidateQueries`, sem desmontar a tela.
- **Outra conta, saída ou acesso removido:** `queryClient.clear()`, navegação com `replace` e tela desmontada.
- `pageshow` com `persisted` confere a sessão de novo, para o Voltar não exibir página em cache.
- Falha de rede não é expiração: mostra erro com nova tentativa.

## 6. Apresentação

**Query:** `authKeys.currentUser(userId)`, com `staleTime: 0`, `retry: false` e `refetchOnWindowFocus: true`. É refeita a cada navegação e após `FORBIDDEN` em qualquer query ou mutation, por tratamento global no `QueryClient`. Não há cache otimista.

**Rotas**

| Caminho | Página | Proteção |
| --- | --- | --- |
| `/login?redirectTo=` | `LoginPage` | Só sem sessão |
| `/account/password` | `ChangePasswordPage` | `ProtectedLayout` |
| `*` | `ConnectionPage` | `ProtectedLayout` |

- Páginas em lazy loading, com `errorElement`. O destino preserva caminho, query e hash.
- `ProtectedLayout` equivale à policy `is_active_user()`: exige sessão e perfil ativo. Traz um cabeçalho mínimo com `UserMenu`, que a 003 substituirá.
- `App.tsx` deixa de impor o cartão estreito a todas as telas; cada layout define o seu.
- `/sales` ainda não existe: após o login, o endereço permanece e aparece a página provisória.

**Formulários:** React Hook Form com Zod, a partir de `config/accountRules.ts`. Dependências novas: `react-hook-form` e `@hookform/resolvers`.

- `autocomplete`: `username`, `current-password` e `new-password`.
- `PasswordInput` tem botão com nome acessível e `aria-pressed`.
- `WRONG_CURRENT_PASSWORD`, `SAME_PASSWORD` e `WEAK_PASSWORD` aparecem no campo; os demais, em `role="alert"`.
- `useBlocker` e `beforeunload` avisam sobre alterações não salvas. A senha nunca é guardada fora do formulário.
- O login mostra o aviso de conexão da 001 quando o Supabase está indisponível ou recusa a chave.

A CSP não muda: `connect-src` já cobre a URL do Supabase.

## 7. Testes

| Tipo | Cobertura |
| --- | --- |
| Unitário | Regras de conta, `safeRedirect`, mapper, erros, opções do CLI, leitura de senha e cada comando com falha em cada passo |
| Integração (MSW) | Login, proteção, menu, troca de senha, expiração, acesso removido e saída |
| Banco (pgTAP) | `profiles` e `is_active_user()` com acesso permitido e negado; tabela de teste compartilhada; autoria após exclusão |
| E2E | Redirecionamento, teclado, 360 px, Voltar e duas abas |
| Docker | CLI real contra o Supabase local e o fluxo completo no navegador |

- Os testes usam só contas fictícias no Supabase local e removem o que criam.
- Os testes da 001 que esperam a tela de conexão pública (`connection.spec.ts`, `container.test.ts`, `App.test.tsx`) mudam para o novo comportamento, sem perder a cobertura de cada critério.
- A CA-002-02 chama `POST /auth/v1/signup` com a chave pública e espera recusa.

## 8. Decisões

A T001 as registra em `architecture.md`.

| ID | Decisão |
| --- | --- |
| D27 | Acesso aos dados decidido por `private.is_active_user()` em toda policy. |
| D28 | `profiles` sem FK para `auth.users`; autoria aponta para `profiles`. |
| D29 | Contas gravadas só pelo CLI, com compensação em vez de trigger. Falha no meio deixa a conta sem acesso. |
| D30 | Regras de senha valem no CLI, na tela e na configuração do Auth. |

## 9. Riscos

- **Ajustes manuais no painel:** podem ser esquecidos. O README os inclui na instalação, e a T010 confere os dois por chamada direta.
- **Backup:** `pg_dump` de `public` leva `profiles`, mas não os logins. Em projeto novo, os autores antigos aparecem só como nomes, e as contas precisam ser recriadas. Restaurar no mesmo projeto pode deixar login sem perfil, resolvido por `user enable`. O README explica.
- **Atualização de instalação existente:** o web novo exige `db migrate` antes. Logins criados pelo painel ficam sem acesso até `user enable`.
- **Tipos gerados:** `database.types.ts` precisa ser regenerado na mesma tarefa da migration.

## 10. Pendências técnicas

| ID | Verificar | Se falhar |
| --- | --- | --- |
| P6 | Redefinir a senha pela API administrativa impede a renovação das sessões antigas, no local e no hospedado. A documentação de sessões indica que sim, mas [há relato de diferença entre os dois](https://github.com/supabase/auth/issues/1579). | Criar função `security definer` executável só por `service_role` que remova as sessões da conta |
| P7 | Efeito de `current_password` e códigos de erro para senha atual errada, com a exigência ligada. A documentação não os lista. | Conferir a senha atual por novo login antes da troca, mantendo a exigência no painel |
| P8 | O bloqueio (`ban_duration`) recusa login e renovação. | Sem impacto nos dados, já protegidos pela D27; ajustar a mensagem da tela |

Resolva no local durante a T005 e a T008; confirme no hospedado na T010. Não presuma o resultado.

## 11. Referências

- [Sessões](https://supabase.com/docs/guides/auth/sessions)
- [Senhas](https://supabase.com/docs/guides/auth/passwords) e [segurança de senha](https://supabase.com/docs/guides/auth/password-security)
- [Gestão de usuários](https://supabase.com/docs/guides/auth/managing-user-data)
- [`updateUserById`](https://supabase.com/docs/reference/javascript/auth-api-updateuserbyid)
