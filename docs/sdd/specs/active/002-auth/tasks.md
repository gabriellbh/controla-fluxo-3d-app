# 002 — Tarefas

[Spec](spec.md) · [Plano](plan.md) · Branch `feat/002-auth` · Um commit por tarefa

Situações: *Pendente*, *Em andamento*, *Bloqueada*, *Concluída*. Ao concluir, registrar arquivos, comandos e resultados reais abaixo da tarefa.

## T001 — Sessão no armazenamento seguro
**Situação:** Concluída · **Depende de:** 001 · **Cobre:** RN-M002-01, RN-M002-04 · **Plano:** §1, §4
- `SecureSessionStorage` e `InstallGuard`, ligados ao início do Supabase.
- **Pronto quando:** os testes cobrem primeira abertura com sessão antiga, abertura seguinte e leitura que falha; nada da sessão aparece em `shared_preferences`.

**Registro:**
- Arquivos: `lib/infrastructure/session/{secure_session_storage,install_guard}.dart`, `lib/infrastructure/supabase/supabase_module.dart` (`startSupabase`), `lib/app/injection.dart` (e `.config.dart`), `lib/main.dart`, `pubspec.yaml`, `pubspec.lock`, `test/infrastructure/session/`.
- `tool/gen.sh`, `dart format lib test tool`, `tool/check.sh`: 238 testes verdes, análise sem avisos.
- Branch `feat/002-auth` criada a partir de `main`, porque `develop` ainda não tem a 001.

## T002 — Domínio e regras de senha
**Situação:** Concluída · **Depende de:** 001 · **Cobre:** RF-M002-02, RF-M002-06, RN-M002-02 · **Plano:** §3
- `Account`, `AuthRepository`, `CheckAccess` e `password_rules.dart`.
- **Pronto quando:** há teste para cada linha da validação, com senha de acentos passando de 72 bytes, e para os quatro resultados de `CheckAccess`.

**Registro:**
- Arquivos: `lib/features/auth/domain/{account,auth_repository,check_access,password_rules}.dart`, `test/features/auth/`.
- `tool/check.sh`: verde.
- Como no web, a nova senha conta caracteres por code point. Senha atual vazia usa a mensagem da spec ("A senha atual está incorreta."), e não a do web.
- `CheckAccess` repassa `sessionExpired`; o `SessionCubit` trata.

## T003 — Dados e contrato
**Situação:** Concluída · **Depende de:** T001, T002 · **Cobre:** CA-M002-01, 02, 05, PM2 · **Plano:** §7
- Datasource, repositório e testes de contrato com contas do CLI: ativa, desativada e inexistente.
- **Pronto quando:** os três casos dão o mesmo erro, a senha atual errada é recusada pelo servidor, a nova funciona, e o resultado da PM2 está em `architecture.md`.

**Registro:**
- Arquivos: `lib/features/auth/data/{auth_datasource,auth_repository_impl}.dart`, `lib/infrastructure/supabase/revocation_detector.dart`, `lib/app/injection.dart`, `test/features/auth/`, `test/contract/{auth_contract_test.dart,create_test_user.sh}`, `architecture.md`.
- `test/contract/create_test_user.sh` (Supabase local) e `flutter test --tags contract`: 11 verdes. `tool/check.sh`: verde.
- Desvio do plano: não há `profile_dto.dart`; o repositório lê só o `name`.
- Acréscimo: `RevocationDetector`. O `gotrue` apaga a sessão na renovação recusada e descarta o motivo, o que mostraria "sessão expirada" para conta desativada (CA-M002-03). Conferido no Supabase local em 28/12/2026: a renovação de usuário banido responde 400 `user_banned`.
- CA-M002-01: as contas de teste são criadas pela API de administração local, e não pelo CLI do web, cujo `.env` pode apontar para a produção. A entrada simultânea no web real **não foi verificada**.

## T004 — Estado da sessão e rotas
**Situação:** Pendente · **Depende de:** T003 · **Cobre:** RF-M002-03, 04, 08, 09, RN-M002-02, RN-M002-03 · **Plano:** §5, §6
- `SessionCubit`, `SessionSignals`, `OpenForms`, `LocalData`, abertura e redirecionamento.
- **Pronto quando:** os testes provam que a rede não encerra a sessão, que o perfil ausente encerra, que sair funciona sem rede e que trocar de conta recria as telas.

## T005 — Tela de login
**Situação:** Pendente · **Depende de:** T004 · **Cobre:** RF-M002-01, RF-M002-02 · **Plano:** §8
- **Pronto quando:** há teste de widget para as situações da §6 da spec, o e-mail é mantido após a recusa e o envio duplo é impossível.

## T006 — Mais, provisória, e saída
**Situação:** Pendente · **Depende de:** T004 · **Cobre:** RF-M002-05, RF-M002-08 · **Plano:** §2
- **Pronto quando:** nome e e-mail aparecem, sair leva ao login, e voltar não mostra tela anterior (CA-M002-06).

## T007 — Trocar senha
**Situação:** Pendente · **Depende de:** T003, T006 · **Cobre:** RF-M002-06 · **Plano:** §7, §8
- Tela cheia; fechar com campo preenchido pergunta antes de descartar.
- **Pronto quando:** cada mensagem aparece no campo certo, e `unknownResult` mostra o texto próprio.

## T008 — Sessão expirada sobre o formulário
**Situação:** Pendente · **Depende de:** T007 · **Cobre:** RF-M002-07, CA-M002-08 · **Plano:** §5, §6, §8
- **Pronto quando:** com o formulário de senha aberto, o teste cobre entrar e continuar, usar outra conta e fechar a folha, com o digitado mantido no primeiro e no terceiro.

## T009 — Validação
**Situação:** Pendente · **Depende de:** T001 a T008 · **Cobre:** CA-M002-01, 03 a 07, PM3
- Em aparelho ou simulador dos dois sistemas: `user disable` com o aplicativo aberto, reabertura em modo avião, gerenciador de senha e reinstalação no iOS.
- **Pronto quando:** cada critério tem evidência com data e aparelho, o que não pôde ser conferido está escrito como **não verificado**, e o índice está em `in_validation`.
