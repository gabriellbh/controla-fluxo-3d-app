# Tarefas — 002

**Status final:** `completed` · **Concluída e arquivada em:** 23/12/2026, depois da reexecução das validações pelo `spec-react-archive`. Os caminhos em `specs/active/` citados nas tarefas são históricos.

**Validação do arquivamento (23/12/2026):** `format:check`, `lint`, `typecheck` e `build` sem falhas; `test` 311/311; `test:e2e` 12/12; `test:docker` 33/33. Depois de `supabase db reset` no local: `db:lint` sem erros, `test:db` 51/51, `users.test.ts` 9/9 e tipos gerados iguais aos versionados. A RNF-002-04 não tem teste automatizado; foi conferida manualmente com `user list` contra um servidor sem resposta, que desistiu aos 10 s com código 1. O projeto hospedado não foi consultado de novo: vale o registro da T010.

Um commit por tarefa, na branch `feat/002-auth-user-cli`. Status possíveis: Pendente, Em andamento, Bloqueada e Concluída. Registre em cada tarefa os arquivos alterados, os comandos executados e os resultados.

## T001 — Cria perfis e a regra de acesso no banco

- **Status:** Concluída
- **Objetivo:** Bloqueio e autoria garantidos pelo banco.
- **Referências:** RN-002-01, RN-002-03, RN-002-04, RN-002-07; plan §2 e §8
- **Dependências:** nenhuma
- **Arquivos:** `supabase/migrations/<timestamp>_create_profiles.sql`, `supabase/tests/`, `supabase/config.jsonc`, `src/infrastructure/supabase/database.types.ts`, `docs/sdd/project/architecture.md`
- **Conclusão:**
  - `db:reset` aplica tudo do zero, e os tipos são regenerados.
  - `authenticated` só lê `profiles`, e só se estiver ativo; `anon` não acessa nada.
  - A proteção permanente detecta `security definer` inseguro.
  - `config.jsonc` exige 10 caracteres e a senha atual.
  - D27 a D30 e P6 a P8 registradas.
- **Testes:** pgTAP com conta ativa, desativada, excluída, sem perfil e sem login; gravação negada. Com tabela de teste: dois usuários editam o mesmo registro (CA-002-04), bloqueio na operação seguinte (CA-002-05) e nome do autor após exclusão (CA-002-08).
- **Commit:** `feat(database): cria perfis e regra de acesso por conta ativa [T001]`
- **Evidência:**
  - Arquivos: `supabase/migrations/20261223212359_create_profiles.sql`, `supabase/tests/02_security_guard.test.sql`, `03_profiles.test.sql`, `04_shared_access.test.sql`, `supabase/config.jsonc`, `database.types.ts`, `architecture.md`.
  - Red: `test:db` falhou em 03 e 04 (`relation "public.profiles" does not exist`).
  - Green: `db:reset` ok; `test:db` 51/51; `db:lint` sem erros; `db:types` regenerado.
  - `typecheck`, `lint`, `format:check` e `test` sem falhas.
  - Após `supabase stop`/`start` (autorizado), o Auth local mostra mínimo 10, senha atual exigida e cadastro desativado.
  - Nota: `supabase migration new` lê a entrada padrão; fora de um terminal, use `< /dev/null`.

## T002 — Amplia as opções do CLI e a leitura de senha

- **Status:** Concluída
- **Objetivo:** Base segura para os comandos de usuário.
- **Referências:** RF-002-09, RF-002-10, RF-002-11, RN-002-02, RN-002-08; plan §3
- **Dependências:** nenhuma
- **Arquivos:** `cli/src/main.ts`, `cli/src/commands/types.ts`, `cli/src/commands/help.ts`, `cli/src/lib/args.ts`, `cli/src/lib/prompt.ts`, `cli/src/lib/password.ts`, `config/accountRules.ts`
- **Conclusão:**
  - Aceita `--email x` e `--email=x`; os comandos da 001 não mudam.
  - `--password` é recusado sem repetir o valor.
  - Sem terminal e sem opção de senha, sai com código 2 na hora.
  - O terminal é restaurado após erro e Ctrl+C.
- **Testes:** Unitários de opções, regras de conta, confirmação divergente, entrada padrão com e sem quebra de linha e senha gerada.
- **Commit:** `feat(cli): aceita opções com valor e leitura segura de senha [T002]`
- **Evidência:**
  - Arquivos: `config/accountRules.ts`, `cli/src/lib/args.ts`, `prompt.ts`, `password.ts`, `cli/src/main.ts`, `commands/types.ts`, `commands/help.ts` e os testes correspondentes.
  - Red: 3 módulos inexistentes e 14 testes de `main.test.ts` falhando. Green: 125/125 em `config` e `cli`.
  - `typecheck`, `lint`, `format:check`, `test` e `build` sem falhas; `--password` recusado no binário gerado, com código 2.
  - Desvio: mensagens de erro de análise deixaram de repetir o nome do comando ou da opção digitada (plan §3).

## T003 — Implementa criação e listagem de contas

- **Status:** Concluída
- **Objetivo:** Criar o primeiro login pelo Docker.
- **Referências:** RF-002-09 a RF-002-12, RF-002-15, RNF-002-04, RN-002-01, RN-002-09; plan §3
- **Dependências:** T001, T002
- **Arquivos:** `cli/src/commands/user/create.ts`, `cli/src/commands/user/list.ts`, `cli/src/lib/accounts.ts`, `cli/src/lib/accountErrors.ts`, `cli/src/main.ts`
- **Conclusão:**
  - Falha ao gravar o perfil desfaz o login.
  - Cada erro da tabela do plano tem mensagem e código próprios.
  - `list` percorre todas as páginas e sinaliza conta sem perfil.
- **Testes:** Unitários de cada passo e erro, mais de uma página e e-mail com maiúsculas; e-mail repetido não altera a conta (CA-002-06).
- **Commit:** `feat(cli): cria e lista contas de usuário [T003]`
- **Evidência:**
  - Arquivos: `cli/src/commands/user/{create,list,shared}.ts`, `cli/src/lib/{accounts,accountErrors}.ts`, `cli/src/main.ts`, `cli/src/testing/fakeSupabase.ts` e testes.
  - Red: módulos inexistentes. Green: 105/105 em `cli`.
  - `typecheck`, `lint`, `format:check`, `test` e `build` sem falhas.
  - Contra o Supabase local: criação, e-mail repetido em maiúsculas recusado (código 1) e listagem.

## T004 — Implementa bloqueio, liberação e exclusão

- **Status:** Concluída
- **Objetivo:** Retirar e devolver o acesso com segurança.
- **Referências:** RF-002-11 a RF-002-15, RN-002-04, RN-002-07, RN-002-09; plan §3
- **Dependências:** T003
- **Arquivos:** `cli/src/commands/user/disable.ts`, `cli/src/commands/user/enable.ts`, `cli/src/commands/user/delete.ts`, `cli/src/lib/accounts.ts`, `cli/src/main.ts`
- **Conclusão:**
  - Falha em qualquer passo deixa a conta sem acesso e orienta repetir.
  - `--yes` sozinho não atinge a última conta ativa (CA-002-11).
  - `enable` recupera conta sem perfil.
- **Testes:** Unitários de ordem, falha em cada passo, repetição, cancelamento, última conta e perfil sem login fora da contagem.
- **Commit:** `feat(cli): desativa, reativa e exclui contas [T004]`
- **Evidência:**
  - Arquivos: `cli/src/commands/user/{disable,enable,delete,target}.ts`, `access.test.ts`, `cli/src/main.ts`.
  - Red: módulos inexistentes. Green: `test`, `typecheck`, `lint`, `format:check` e `build` sem falhas.
  - Contra o Supabase local: `--yes` recusado na última conta; desativar, reativar e excluir concluídos.
  - `disable` e `delete` aceitam `--yes` e `--allow-last-account`.

## T005 — Implementa a redefinição de senha

- **Status:** Concluída
- **Objetivo:** Recuperar o acesso e encerrar sessões antigas.
- **Referências:** RF-002-08 a RF-002-12, RN-002-02, RN-002-06, RN-002-08; plan §3; P6, P8
- **Dependências:** T004
- **Arquivos:** `cli/src/commands/user/resetPassword.ts`, `cli/src/main.ts`, `tests/docker/users.test.ts`, `docs/sdd/project/architecture.md`; migration e pgTAP se a P6 falhar
- **Conclusão:**
  - A senha antiga e a renovação da sessão antiga são recusadas.
  - Conta desativada continua desativada.
  - P6 e P8 verificadas no local e registradas.
- **Testes:** Contra o Supabase local, pelo CLI: ciclo completo dos seis comandos, nova conta com o e-mail de uma excluída (RN-002-09), CA-002-05, CA-002-06, CA-002-07 e ausência de segredos na saída (CA-002-12).
- **Commit:** `feat(cli): redefine senha e encerra sessões anteriores [T005]`
- **Evidência:**
  - Arquivos: `cli/src/commands/user/resetPassword.ts` e teste, `cli/src/main.ts`, `tests/docker/users.test.ts`, `architecture.md`.
  - Red: módulo inexistente. Green: 131/131 em `cli`.
  - `vitest --config vitest.docker.config.ts tests/docker/users.test.ts`: 8/8 contra o Supabase local.
  - P6 e P8 confirmadas no local, com controle de que a sessão renovava antes. Não foi preciso migration.

## T006 — Cria o domínio e os dados de autenticação

- **Status:** Concluída
- **Objetivo:** Acesso ao Auth isolado da tela.
- **Referências:** RF-002-02, RF-002-03, RF-002-05, RF-002-06, RN-002-05; plan §4
- **Dependências:** T001, T002
- **Arquivos:** `src/features/auth/domain/`, `src/features/auth/data/`, `src/core/errors/`, `src/infrastructure/supabase/client.ts`
- **Conclusão:**
  - A tela recebe entidade, nunca a linha do banco.
  - Conta inexistente, senha errada, desativada e sem perfil geram o mesmo erro.
  - A saída remove a sessão local mesmo sem rede.
- **Testes:** Unitários de mapper, códigos de erro e `safeRedirect` com endereços externos, `//` e `/\`; repositório com MSW.
- **Commit:** `feat(auth): cria domínio e acesso aos dados de autenticação [T006]`
- **Evidência:**
  - Arquivos: `src/features/auth/{domain,data}/`, `src/core/errors/`, `src/infrastructure/supabase/client.ts`, `src/testing/supabaseAuth.ts`.
  - Red: 4 suítes sem módulo e os novos códigos de erro falhando. Green: 214/214.
  - `typecheck`, `lint`, `format:check` e `build` sem falhas.
  - Sondagem no local (P7): sem senha atual `current_password_required`; errada `current_password_invalid`; igual `same_password`; curta `weak_password`.

## T007 — Cria o login e protege as rotas

- **Status:** Concluída
- **Objetivo:** Só usuários ativos veem o sistema.
- **Referências:** RF-002-01 a RF-002-04, RF-002-06, RF-002-08, RNF-002-01 a RNF-002-03, RN-002-04, RN-002-05; plan §5 e §6
- **Dependências:** T006
- **Arquivos:** `src/features/auth/presentation/`, `src/features/connection/presentation/`, `src/app/`, `src/shared/ui/`, `package.json`, `tests/e2e/`
- **Conclusão:**
  - `/login` é a única rota pública, e a página pedida é retomada (CA-002-03).
  - O menu mostra nome e e-mail e permite sair.
  - Voltar e as outras abas mostram o login após a saída (CA-002-10).
  - Conta desativada é levada ao login com aviso.
  - Os avisos de conexão da 001 aparecem no login.
- **Testes:** Integração de cada situação da spec §7, exceto troca de senha e expiração; E2E de redirecionamento, teclado, 360 px, Voltar e duas abas. `connection.spec.ts` e `App.test.tsx` atualizados.
- **Commit:** `feat(auth): adiciona login, menu do usuário e proteção de rotas [T007]`
- **Evidência:**
  - Arquivos: `src/features/auth/presentation/`, `src/features/connection/presentation/`, `src/app/`, `src/shared/ui/{input,password-input,form-field,dropdown-menu,centered-layout}.tsx`, `src/testing/`, `src/infrastructure/supabase/client.ts`, `tests/e2e/`, `package.json`.
  - Red: 20 testes de `src/app` falhando. Green: `test` e `playwright test` (12/12) sem falhas.
  - `typecheck`, `lint`, `format:check` e `build` sem falhas. Dependências: `react-hook-form` 7.94.0 e `@hookform/resolvers` 7.0.26.
  - Desvio: o client web passou a usar `db.retry: false`, porque o PostgREST repetia sozinho e atrasava o aviso de rede.

## T008 — Adiciona troca de senha e sessão expirada

- **Status:** Concluída
- **Objetivo:** Trocar a senha e não perder o que foi digitado.
- **Referências:** RF-002-04, RF-002-05, RF-002-07, RN-002-02; plan §5 e §6; P7
- **Dependências:** T007
- **Arquivos:** `src/features/auth/presentation/`, `src/shared/ui/`, `src/app/router.tsx`, `docs/sdd/project/architecture.md`
- **Conclusão:**
  - Senha atual errada aparece no campo e não troca a senha.
  - Sair com campos preenchidos pede confirmação.
  - Após expirar, a mesma conta mantém o formulário (CA-002-09); outra conta descarta tudo.
  - P7 verificada no local e registrada.
- **Testes:** Integração de validações, erros, expiração, mesma conta e outra conta; troca real com senha atual certa e errada no Supabase local.
- **Commit:** `feat(auth): permite trocar a senha e retomar sessão expirada [T008]`
- **Evidência:**
  - Arquivos: `src/features/auth/presentation/` (`ChangePasswordPage`, `SessionExpiredDialog`, `SessionProvider`), `src/shared/ui/{dialog,confirm-dialog,unsaved-changes-guard}.tsx`, `src/shared/lib/unsavedChanges.ts`, `src/app/`, `src/testing/`, `tests/docker/users.test.ts`, `eslint.config.js`, `tsconfig.node.json`, `vitest.docker.config.ts`, `architecture.md`.
  - Red: 19 testes de `account.test.tsx` falhando. Green: 259/259 no filtro `src/`; `test`, `test:e2e`, `typecheck`, `lint`, `format:check` e `build` sem falhas.
  - Supabase local: 9/9 em `users.test.ts`, com troca real (atual errada, igual e certa). P7 confirmada; o plano B não foi necessário.

## T009 — Testa o fluxo completo e documenta

- **Status:** Concluída
- **Objetivo:** Comprovar os critérios com a imagem real e permitir o primeiro login pelo README.
- **Referências:** CA-002-01, CA-002-02, CA-002-05, CA-002-07, CA-002-12; plan §7 e §9
- **Dependências:** T005, T008
- **Arquivos:** `tests/docker/`, `README.md`
- **Conclusão:**
  - Conta criada pelo container entra pelo navegador (CA-002-01).
  - Cadastro com a chave pública é recusado (CA-002-02).
  - `container.test.ts` cobre os critérios da 001 com o login ativo.
  - O README cobre os dois ajustes de senha no painel, o primeiro login, os seis comandos, a automação com `-T`, a atualização e o backup de contas.
  - Avisos do README que diziam não haver login foram removidos.
- **Testes:** `lint`, `typecheck`, `format:check`, `test`, `test:db`, `test:e2e`, `test:docker` e `build`; comandos do README executados contra o Supabase local.
- **Commit:** `test(auth): valida login e CLI pela imagem e documenta o uso [T009]`
- **Evidência:**
  - Arquivos: `tests/docker/{login.test.ts,authStub.ts,container.test.ts,dbMigrate.test.ts}`, `README.md`, `supabase/tests/03_profiles.test.sql`.
  - `lint`, `typecheck`, `format:check`, `db:lint` e `build` sem falhas; `test` 311/311; `test:db` 51/51; `test:e2e` 12/12; `test:docker` 33/33.
  - Comandos do README (`help`, `create`, `list`, `reset-password`, `disable`, `enable`, `delete`) executados por `docker compose run -T` contra o Supabase local, todos com código 0. O roteiro de instalação em projeto hospedado fica para a T010.
  - Correções: os bancos descartáveis dos testes da 001 não tinham o schema `auth` (criado um substituto mínimo); o teste pgTAP 8 contava perfis alheios ao teste.
  - Pendente de conferência: os rótulos dos dois ajustes de senha no painel não constam na documentação consultada; confirmar na T010.

## T010 — Valida em projeto hospedado

- **Status:** Concluída
- **Objetivo:** Aceite em ambiente real.
- **Referências:** CA-002-01, CA-002-02, CA-002-05, CA-002-07; P6, P7, P8
- **Dependências:** T009
- **Arquivos:** `docs/sdd/specs/active/002-auth-user-cli/tasks.md`, `docs/sdd/index.md`, `docs/sdd/project/architecture.md`
- **Conclusão:**
  - Os ajustes do painel foram feitos e conferidos: senha curta e senha atual ausente são recusadas em chamada direta.
  - P6, P7 e P8 confirmadas no hospedado.
  - Contas de teste removidas; evidências sem chaves nem senhas.
  - Status alterado para `in_validation`.
- **Testes:** Roteiro com o usuário, que autoriza o uso do projeto e altera o painel. Sem isso, a tarefa fica Bloqueada.
- **Commit:** `docs(specs): registra validação do login e do CLI [T010]`
- **Execução parcial (23/12/2026), autorizada pelo usuário, no projeto hospedado:**
  - `db migrate` aplicou só `20261223212359_create_profiles.sql`; `doctor` com os 5 itens `[ok]`; não havia contas.
  - CA-002-01: conta criada pelo container entrou pela imagem e voltou a `/sales`.
  - CA-002-02: `signup_disabled` e `anonymous_provider_disabled`.
  - CA-002-07 e P6: senha antiga `invalid_credentials`, nova aceita, sessão antiga `refresh_token_not_found`.
  - CA-002-05 e P8: perfis visíveis de 1 para 0, login e renovação `user_banned`, tela levada ao login com o aviso.
  - CA-002-12: sem senhas nem chave na saída do CLI.
  - **Falhou:** troca sem senha atual, com senha atual errada e com 9 caracteres foram **aceitas** por chamada direta (P7).
  - Conta de teste excluída (`user list` sem contas). Fica um perfil `deleted` chamado "CF3D validacao", como prevê o projeto.
- **Nova execução (23/12/2026), depois de o usuário ajustar o painel:** o mesmo roteiro passou inteiro.
  - P7: sem senha atual `current_password_required`; errada `current_password_invalid`; 9 caracteres `weak_password`; certa aceita.
  - CA-002-01, 02, 05, 07 e 12, P6 e P8 repetidos com o mesmo resultado.
  - Conta de teste excluída. A conta do usuário não foi alterada. Ficam dois perfis `deleted` chamados "CF3D validacao".

## Rastreabilidade

| Requisito | Tarefas | Requisito | Tarefas |
| --- | --- | --- | --- |
| RF-002-01 | T007 | RF-002-09 | T002, T003, T005 |
| RF-002-02 | T006, T007 | RF-002-10 | T002, T003, T005 |
| RF-002-03 | T006, T007 | RF-002-11 | T002 a T005 |
| RF-002-04 | T007, T008 | RF-002-12 | T003 a T005 |
| RF-002-05 | T006, T008 | RF-002-13 | T004 |
| RF-002-06 | T006, T007 | RF-002-14 | T004 |
| RF-002-07 | T008 | RF-002-15 | T003, T004 |
| RF-002-08 | T005, T007 | RNF-002-01 a 03 | T007, T008 |
| RNF-002-04 | T003 | RN-002-01 | T001, T003 |
| RN-002-02 | T001, T002, T005, T008 | RN-002-03 | T001 |
| RN-002-04 | T001, T004, T007 | RN-002-05 | T006, T007 |
| RN-002-06 | T005, T010 | RN-002-07 | T001, T004 |
| RN-002-08 | T002, T005, T009 | RN-002-09 | T003, T004, T005 |

| Critério | Tarefas | Critério | Tarefas |
| --- | --- | --- | --- |
| CA-002-01 | T009, T010 | CA-002-07 | T005, T009, T010 |
| CA-002-02 | T009, T010 | CA-002-08 | T001 |
| CA-002-03 | T007 | CA-002-09 | T008 |
| CA-002-04 | T001 | CA-002-10 | T007 |
| CA-002-05 | T001, T005, T009, T010 | CA-002-11 | T004 |
| CA-002-06 | T003, T005 | CA-002-12 | T005, T009 |
