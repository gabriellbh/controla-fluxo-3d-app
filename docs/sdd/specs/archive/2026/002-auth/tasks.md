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
**Situação:** Concluída · **Depende de:** T003 · **Cobre:** RF-M002-03, 04, 08, 09, RN-M002-02, RN-M002-03 · **Plano:** §5, §6
- `SessionCubit`, `SessionSignals`, `OpenForms`, `LocalData`, abertura e redirecionamento.
- **Pronto quando:** os testes provam que a rede não encerra a sessão, que o perfil ausente encerra, que sair funciona sem rede e que trocar de conta recria as telas.

**Registro:**
- Arquivos: `lib/core/{open_forms,session_signals}.dart`, `lib/infrastructure/session/local_data.dart`, `lib/features/auth/presentation/{session_cubit,splash_page}.dart`, `lib/app/{app,router,start,login_gate,injection}.dart`, `lib/main.dart`, `test/features/auth/`, `test/infrastructure/session/local_data_test.dart`. `login_page.dart` e `more_page.dart` nascem vazias (T005 e T006).
- `tool/check.sh`: 290 verdes. `flutter test --tags contract`: 11 verdes.
- Desvios do plano: a chave pelo `id` da conta fica em cada página autenticada, porque acima do roteador o `Navigator` (`GlobalKey`) só mudaria de lugar; `path_provider` entrou como dependência direta para limpar a pasta temporária; a montagem foi para `app/start.dart`, porque `getIt` só vale em `app/`.
- O perfil só é conferido ao voltar do segundo plano com sessão ativa, para não atropelar um login em andamento.
- A tela de conexão da 001 cobre o login quando o banco está fora do ar ou desatualizado.
- **Para as próximas specs:** depois que o cliente apaga a sessão, consultas e gravações em tabelas saem anônimas e podem voltar `42501`, e não sessão expirada. Quem gravar deve conferir a sessão e publicar em `SessionSignals`.

## T005 — Tela de login
**Situação:** Concluída · **Depende de:** T004 · **Cobre:** RF-M002-01, RF-M002-02 · **Plano:** §8
- **Pronto quando:** há teste de widget para as situações da §6 da spec, o e-mail é mantido após a recusa e o envio duplo é impossível.

**Registro:**
- Arquivos: `lib/features/auth/presentation/{auth_widgets.dart,login/login_cubit.dart,login/login_page.dart}`, `lib/app/{router,start}.dart`, `lib/core/errors/app_error.dart`, `test/features/auth/`, `test/core/errors/error_mapper_test.dart`.
- `tool/check.sh`: 302 verdes, com 360 px e fonte em 200%.
- Divergência: a mensagem de login recusado ganhou o ponto final da §6 desta spec e do design. A tabela da spec 001 (arquivada, não editada) mostra sem ponto.
- Sem conferir o perfil depois do login (rede caiu), o aplicativo sai e mostra a falha de conexão, como o web.

## T006 — Mais, provisória, e saída
**Situação:** Concluída · **Depende de:** T004 · **Cobre:** RF-M002-05, RF-M002-08 · **Plano:** §2
- **Pronto quando:** nome e e-mail aparecem, sair leva ao login, e voltar não mostra tela anterior (CA-M002-06).

**Registro:**
- Arquivos: `lib/app/more/more_page.dart`, `lib/app/{router,start}.dart`, `test/features/auth/{more_test,auth_app}.dart`.
- `tool/check.sh`: verde.
- A faixa "Sem conexão. Os dados podem estar desatualizados." (texto da 003) aparece em "Mais" quando o perfil não pôde ser conferido.
- A confirmação de saída só aparece com formulário alterado; o texto de rascunho do design entra na 003.
- "Trocar senha" leva a uma rota criada na T007.

## T007 — Trocar senha
**Situação:** Concluída · **Depende de:** T003, T006 · **Cobre:** RF-M002-06 · **Plano:** §7, §8
- Tela cheia; fechar com campo preenchido pergunta antes de descartar.
- **Pronto quando:** cada mensagem aparece no campo certo, e `unknownResult` mostra o texto próprio.

**Registro:**
- Arquivos: `lib/features/auth/presentation/password/{change_password_cubit,change_password_page}.dart`, `lib/app/router.dart`, `test/features/auth/change_password_test.dart`.
- `tool/check.sh`: 319 verdes, com 360 px e fonte em 200%.
- Enviando, a tela não fecha. Nova senha e repetição são conferidas no envio.

## T008 — Sessão expirada sobre o formulário
**Situação:** Concluída · **Depende de:** T007 · **Cobre:** RF-M002-07, CA-M002-08 · **Plano:** §5, §6, §8
- **Pronto quando:** com o formulário de senha aberto, o teste cobre entrar e continuar, usar outra conta e fechar a folha, com o digitado mantido no primeiro e no terceiro.

**Registro:**
- Arquivos: `lib/features/auth/presentation/session_expired/{reauth_cubit,session_expired_sheet}.dart`, `session_cubit.dart`, `lib/core/open_forms.dart`, `lib/app/{app,start}.dart`, `test/features/auth/`.
- `tool/check.sh`: 329 verdes, com a folha em 360 px e fonte em 200%.
- Caso não previsto no plano: fechar a folha e depois o formulário deixava a pessoa em "Mais" sem sessão. Agora o último formulário fechado nesse estado leva ao login com "Sua sessão expirou. Entre novamente." (RF-M002-09).
- A folha não fecha por arrasto, e não fecha enquanto envia.

## T009 — Validação
**Situação:** Concluída · **Depende de:** T001 a T008 · **Cobre:** CA-M002-01, 03 a 06 (CA-M002-07 e PM3 adiados em 28/12/2026)
- Em aparelho ou simulador dos dois sistemas: `user disable` com o aplicativo aberto, reabertura em modo avião e gerenciador de senha. A reinstalação no iOS saiu desta entrega.
- **Pronto quando:** cada critério tem evidência com data e aparelho, o que não pôde ser conferido está escrito como **não verificado**, e o índice está em `in_validation`.

**Registro:**
- 28/12/2026, decisão do usuário: validar **somente no Android**, em aparelho físico (a máquina não sustenta emulador e simulador). Tudo o que é do iOS fica **não verificado**: CA-M002-07, PM3, gerenciador de senha e reabertura no iOS.
- 28/12/2026: `tool/check.sh` com 329 testes verdes; contrato com 11 verdes no Supabase local; APK `dev` e pacote do simulador iOS compilam.
- Aparelho: POCO X8 Pro, Android 17. A instalação por USB foi recusada (`INSTALL_FAILED_USER_RESTRICTED`); falta liberar no aparelho. Nenhum critério foi conferido nele ainda.
- O contrato rodou numa cópia do projeto, porque o `config/dev.json` passou a apontar para um projeto hospedado; o arquivo não foi usado nem alterado.
- 28/12/2026, POCO X8 Pro (Android 17): instalação liberada. Conferido: a tela de login abre, e a senha errada mostra "E-mail ou senha inválidos." mantendo o e-mail (parte da CA-M002-02); sem sessão e sem servidor, aparece a tela de banco fora do ar. O login válido **não foi concluído**: os campos receberam texto que não veio do teste, e a automação foi interrompida.
- 28/12/2026, POCO X8 Pro, segunda rodada (Supabase local por `adb reverse`, pacote `dev` de depuração):
  - Login válido entra e "Mais" mostra nome e e-mail (RF-M002-05).
  - CA-M002-04, **parcial**: reaberto sem alcançar o servidor, entrou com o e-mail e a faixa de aviso; com o servidor de volta, a faixa sumiu. O modo avião não foi ligado.
  - **Problema em aberto:** em "Trocar senha", toques por `adb` não deram foco aos campos, nem acionaram "Mostrar" ou "X". No teste de widget o toque dá foco. Causa não determinada: falta conferir com o dedo. Se reproduzir, a T007 é reaberta.
  - A rodada foi interrompida porque o Supabase local reiniciou (banco e Auth recém-subidos).
  - **Não verificados:** CA-M002-03, CA-M002-05 no aparelho, CA-M002-06 no aparelho, gerenciador de senha e reabertura em modo avião.

- 28/12/2026: o usuário tocou com o dedo em "Trocar senha", e o campo e "Mostrar" responderam. A falha anterior era da automação por `adb`; a T007 não é reaberta. O restante da T009 será conferido à mão pelo usuário.
- 28/12/2026, **verificação manual relatada pelo usuário** no POCO X8 Pro (Android 17): "teste realizado no device físico e tudo ok", com a tarefa aprovada por ele. Sem detalhe por passo. As contas preparadas para o roteiro não registraram login no banco local, então não há evidência própria do que foi exercitado.
- 28/12/2026, validação final: `tool/check.sh` com 329 verdes; `flutter test --tags contract` com 11 verdes no Supabase local.
- 28/12/2026, **verificação manual relatada pelo usuário** na conferência de arquivamento: CA-M002-01 (conta criada pelo CLI entra no aplicativo e no web ao mesmo tempo) e CA-M002-05 (senha trocada no aplicativo funciona no web) "testei e funcionou". Sem detalhe de aparelho ou ambiente.
- 28/12/2026, decisão do usuário: **adiar o iOS** (CA-M002-07 e PM3), que não foi testado. Depende de revisão da `spec.md` pelo `spec-flutter-planner`.
- 28/12/2026, conferência de arquivamento (commit `62fd419`): `tool/check.sh` com 329 verdes; `flutter test --tags contract` com 11 verdes no Supabase local.
- 28/12/2026, revisão da spec pelo `spec-flutter-planner`: CA-M002-07 e PM3 saem dos critérios desta entrega como **adiados e não verificados**. Onde serão cobrados ficou em aberto naquela revisão (spec §9).
- 28/12/2026, decisão do usuário: o CA-M002-07 e a PM3 serão cobrados na M015.
- 28/12/2026: funcionalidade **`completed`** e arquivada, com aprovação do usuário.

| Critério | Evidência |
| --- | --- |
| CA-M002-01 | contrato (dois clientes); conta criada pelo CLI e entrada simultânea no web pelo relato do usuário |
| CA-M002-02 | contrato e widget; senha errada também no aparelho |
| CA-M002-03 | widget e unitário; aparelho pelo relato do usuário |
| CA-M002-04 | widget; aparelho sem servidor (automação) e relato do usuário |
| CA-M002-05 | contrato e widget; aparelho e web pelo relato do usuário |
| CA-M002-06 | widget; aparelho pelo relato do usuário |
| CA-M002-07 | **adiado, não verificado** (iOS); fora desta entrega |
| CA-M002-08 | widget. Aparelho: **não verificada** (não estava no roteiro) |
| PM3 | **adiada, não verificada** (iOS); fora desta entrega |

