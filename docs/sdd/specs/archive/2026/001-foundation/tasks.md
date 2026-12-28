# 001 — Tarefas

[Spec](spec.md) · [Plano](plan.md) · Branch `feat/001-foundation` · Um commit por tarefa

Situações: *Pendente*, *Em andamento*, *Bloqueada*, *Concluída*. Ao concluir, registrar arquivos, comandos e resultados reais abaixo da tarefa.

## T001 — Criar o projeto
**Situação:** Concluída · **Depende de:** — · **Cobre:** RF-M001-01 · **Plano:** §1 a §3
- `flutter create` na raiz, organização `br.com`, só Android e iOS, sem apagar `docs/` e `.claude/`. Trocar o `.gitignore`.
- Pacotes da §2, versão do Flutter no `pubspec.yaml`, `analysis_options.yaml` rígido, Android API 26, iOS 15 e só retrato.
- **Pronto quando:** `pubspec.lock` está versionado, `flutter analyze` não acusa nada e o aplicativo vazio abre nos dois sistemas.

**Registro (27/12/2026)**
- Feito: `flutter create`, `.gitignore`, pacotes da §2, Flutter 3.47.8 no `pubspec.yaml`, `analysis_options.yaml`, `applicationId`/bundle `br.com.controle3d`, API 26, iOS 15, só retrato.
- `flutter analyze`: sem avisos. `pubspec.lock` versionado.
- **Bloqueio:** disco cheio. `flutter build apk --debug` e `flutter build ios --simulator --debug` falharam com `No space left on device`; o emulador Android pede 7,4 GB livres. Falta provar que o aplicativo abre nos dois sistemas.

**Atualização (27/12/2026)**
- Disco liberado. APK e build de simulador iOS compilam. O app vazio abriu no simulador iOS (iPhone Duo, iOS 27.2).
- **Falta:** abrir no Android. Por decisão do usuário, a verificação em aparelho fica para depois, no aparelho físico.

**Conclusão (28/12/2026)**
- Verificação manual **informada pelo usuário** em 28/12/2026 ("testes realizado"); aparelho e sistema não informados. Cobre a abertura do aplicativo nos dois sistemas.

## T002 — Comandos e regras de arquitetura
**Situação:** Concluída · **Depende de:** T001 · **Cobre:** RF-M001-02, RN-M001-02 · **Plano:** §3, §6
- `tool/check.sh` (formato, análise e testes), `gen.sh`; `test/architecture/` com `double` e fronteiras de importação.
- **Pronto quando:** um `double` ou uma importação proibida, postos de propósito, reprovam o teste.

**Registro (27/12/2026)**
- Arquivos: `tool/check.sh`, `tool/gen.sh`, `dart_test.yaml`, `test/architecture/`.
- `tool/check.sh`: código 0. Um `double` posto de propósito em `lib/` reprovou o teste; `double` e importações proibidas também têm casos no próprio teste.
- `gen.sh` é exercitado na T006, quando há código a gerar.

## T003 — Ambientes
**Situação:** Concluída · **Depende de:** T001 · **Cobre:** RF-M001-04 a 07, RN-M001-01 · **Plano:** §4
- `AppEnv.parse` com testes; `check_env.dart`, `run.sh`, `build.sh`, `config/example.json`; flavors, schemes, nomes e ícones.
- **Pronto quando:** os testes cobrem valor ausente, chave `sb_secret_`, HTTP em produção e ambiente trocado; os dois aplicativos ficam instalados lado a lado; `run.sh dev` abre o aplicativo (CA-M001-01).

**Registro (27/12/2026)**
- Arquivos: `lib/app/env.dart`, `tool/check_env.dart`, `run.sh`, `build.sh`, `config/example.json`, flavors no Android, schemes `dev`/`prod` e `Info-dev.plist` no iOS, ícones provisórios em `assets/icons/`.
- Testes de `AppEnv.parse`: valor ausente, chave `sb_secret_`, HTTP em produção, ambiente trocado. `tool/build.sh` gerou `dev` e `prod` para APK e simulador iOS (os quatro, código 0).
- **Pendente (manual, no aparelho físico):** instalar os dois lado a lado e `tool/run.sh dev` abrir o app (CA-M001-01).
- No emulador Android o endereço é `10.0.2.2`: `tool/run.sh dev --dart-define=SUPABASE_URL=http://10.0.2.2:54321` (a confirmar no aparelho).

**Conclusão (28/12/2026)**
- Verificação manual **informada pelo usuário** em 28/12/2026 ("testes realizado"); aparelho e sistema não informados. Cobre os dois aplicativos lado a lado e `tool/run.sh dev` (CA-M001-01).

## T004 — Decimais
**Situação:** Concluída · **Depende de:** T002 · **Cobre:** RN-M001-02 · **Plano:** §6
- `decimal.dart` e `decimal_math.dart`, com os casos de `decimal.test.ts` e `decimalMath.test.ts` do web.
- **Pronto quando:** todos os casos do web passam, inclusive `1.234`, `1234.56`, `-R$ 1,00` e divisão por zero.

**Registro (27/12/2026)**
- Arquivos: `lib/core/decimal.dart`, `lib/core/decimal_math.dart`, `test/core/decimal_test.dart`, `test/core/decimal_math_test.dart`.
- `tool/check.sh`: código 0, 124 testes verdes, com os casos de `decimal.test.ts` e `decimalMath.test.ts` do web (commit `791d956` de lá) e alguns a mais (sinal na divisão e no resto).

## T005 — Erros, tempo limite e repetição
**Situação:** Concluída · **Depende de:** T002 · **Cobre:** RF-M001-08, RN-M001-03 a 05 · **Plano:** §5
- `AppError`, `mapError`, `TimeoutClient`, `retryRead` e `log.dart`.
- **Pronto quando:** há um teste por linha da §5 da spec (CA-M001-05); gravação com tempo esgotado chega uma só vez ao servidor falso e vira `unknownResult`; `toString()` não traz o texto original.

**Registro (27/12/2026)**
- Arquivos: `lib/core/errors/`, `lib/core/log.dart`, `lib/infrastructure/http/`, `lib/infrastructure/supabase/supabase_errors.dart`, `test/core/errors/`, `test/infrastructure/network_test.dart`.
- `tool/check.sh`: código 0, 182 testes verdes.
- **Desvio do plano §5:** `mapError` fica em `core/` sem depender do Supabase; a tradução das exceções do pacote é `mapSupabaseError`, em `infrastructure/supabase/`, porque a constituição §3 restringe o cliente a `data/` e `infrastructure/`.
- Acréscimos à classificação: `PGRST000` a `002` são `unavailable`; `PGRST003` segue a regra do `504`; sucesso com corpo ilegível em gravação é `unknownResult`.
- A repetição do cliente é desligada na T006 (`retryEnabled: false`).

## T006 — Cliente Supabase e paginação
**Situação:** Concluída · **Depende de:** T003, T005 · **Cobre:** RF-M001-11 · **Plano:** §7
- `supabase_module.dart`, `page.dart` e injeção.
- **Pronto quando:** os casos de `page.test.ts` do web passam, inclusive página além do fim, total que muda e item repetido.

**Registro (27/12/2026)**
- Arquivos: `lib/core/page_result.dart`, `lib/infrastructure/supabase/page.dart`, `supabase_module.dart`, `test/infrastructure/page_test.dart`.
- `tool/check.sh`: código 0, com os casos de `page.test.ts` do web. A injeção (`lib/app/injection.dart`) entra no commit da T008.
- **Desvio:** usa `SupabaseClient` direto, sem `Supabase.initialize`, que guardaria a sessão fora do armazenamento seguro. A sessão fica em memória até a 002.

## T007 — Provar o decimal exato
**Situação:** Concluída · **Depende de:** T004, T006 · **Cobre:** CA-M001-02, PM1 · **Plano:** §10
- `test/contract/`, com a marca `contract`, e as instruções para criar a conta de teste no Supabase local.
- **Pronto quando:** os valores voltam idênticos por tabela e por função. O resultado é registrado em `architecture.md`. **Se falhar, parar e avisar**: as demais specs dependem disto.

**Registro (27/12/2026)**
- Arquivos: `test/contract/decimal_contract_test.dart`, `test/contract/create_test_user.sh`, `architecture.md` (PM1).
- `test/contract/create_test_user.sh` e `flutter test --tags contract`: código 0, 4 testes verdes contra o Supabase local. Nenhum registro `contract-%` sobrou em materiais, impressoras, produtos, canais e vendas. A conta de teste fica no banco local.
- **Desvios do plano §10:** a venda é criada concluída (o relatório só soma concluída), depois cancelada e excluída, sem precisar de `db:reset`. A conta é criada pela API local, e não pelo CLI do web, porque o `.env` do web aponta para o Supabase hospedado.

## T008 — Tela de conexão
**Situação:** Concluída · **Depende de:** T006 · **Cobre:** RF-M001-06, 09, 10 · **Plano:** §8
- `features/connection/`, rota `/` e tela de configuração inválida.
- **Pronto quando:** há teste de widget para cada situação da §6 da spec e, com o Supabase local parado e religado, "Tentar novamente" reconecta (CA-M001-04). Pedir autorização antes de parar os contêineres.

**Registro (27/12/2026)**
- Arquivos: `lib/features/connection/`, `lib/app/app.dart`, `router.dart`, `injection.dart`, `injection.config.dart`, `lib/main.dart`, `test/features/connection/`.
- `tool/gen.sh` e `tool/check.sh`: código 0. Testes de widget para as cinco situações e 10 goldens (390 px e 360 px com fonte em 200%).
- Goldens **aprovados pelo usuário** em 27/12/2026 como visual provisório (tema do Material; o do design chega na 003). Têm a marca `golden`, valem no macOS e ficam fora da integração contínua.
- **Pendente (manual, no aparelho físico):** CA-M001-04, com o Supabase local parado e religado (pedir autorização antes de parar os contêineres).

**Conclusão (28/12/2026)**
- Verificação manual **informada pelo usuário** em 28/12/2026 ("testes realizado"); aparelho e sistema não informados. Cobre "Tentar novamente" com o Supabase parado e religado (CA-M001-04).

## T009 — GitHub Actions
**Situação:** Concluída · **Depende de:** T002, T003 · **Cobre:** RF-M001-03 · **Plano:** §9
- **Pronto quando:** o `check.yml` passa em um envio real, e um teste quebrado de propósito em branch o reprova. O envio exige autorização do usuário.

**Registro (27/12/2026)**
- Arquivo: `.github/workflows/check.yml` (actions: checkout v7, setup-java v6, flutter-action v2). Os goldens também ficam fora (só valem no macOS).
- YAML lido sem erro. **Nunca executado:** falta autorização do usuário para o envio, e depois a prova com um teste quebrado em branch.

**Atualização (28/12/2026)**
- Envio feito pelo usuário. Execução [52212385934](https://github.com/gabriellbh/controla-fluxo-3d-app/actions/runs/52212385934) em `cc0c1e5`: job `check` com sucesso em todos os passos, inclusive o pacote Android de desenvolvimento.
- Job `ios` ignorado, como previsto (só em PR para `main` ou acionamento manual); ainda não executado.
- **Falta:** provar que um teste quebrado de propósito, em branch, reprova o workflow.

**Conclusão (28/12/2026)**
- Prova de reprovação, autorizada pelo usuário: branch `test/001-ci-failure` com um teste quebrado, execução [52213873733](https://github.com/gabriellbh/controla-fluxo-3d-app/actions/runs/52213873733), `failure` no passo "Testes". A branch foi apagada no GitHub e na máquina.

## T010 — Validação e documentação
**Situação:** Concluída · **Depende de:** T001 a T009 · **Cobre:** CA-M001-01, CA-M001-03
- `README.md` com preparo, comandos, endereços locais e testes de contrato; `CLAUDE.md` do projeto, apontando para a constituição.
- Buscar `sb_secret_` e a conexão do banco nos pacotes gerados, dos dois sistemas.
- **Pronto quando:** um clone limpo abre o aplicativo seguindo só o README, a busca não encontra nada, e o índice está em `in_validation`.

**Registro (27/12/2026)**
- Arquivos: `README.md`, `CLAUDE.md`, `ios/Runner/Info-dev.plist` (permissão de rede local, para o aparelho físico).
- Clone limpo com `config/dev.json`: `tool/check.sh` e `tool/build.sh dev apk --debug` com código 0.
- Busca em `prod` (APK e iOS de aparelho, release) e `dev` (APK e simulador iOS): chave secreta local e conexão do banco, nada. `sb_secret_` só nos pacotes de depuração, e é a constante de prefixo do pacote `supabase` colada ao texto seguinte, não uma chave. Chave `sb_secret_` em `config/dev.json` foi recusada pelo `build.sh`.
- **Pendente:** abrir o aplicativo a partir do clone em aparelho (CA-M001-01) e concluir T001, T003, T008 e T009.

**Conclusão (28/12/2026)**
- Verificação manual **informada pelo usuário** em 28/12/2026 ("testes realizado"); aparelho e sistema não informados. Cobre a abertura do aplicativo (CA-M001-01). T001 a T009 concluídas.

## Fecho — `completed` em 28/12/2026

Conferido no arquivamento, em `57766de`:

- `tool/check.sh`: código 0, 231 testes verdes, análise sem avisos.
- `flutter test --tags contract --dart-define-from-file=config/contract.json`: código 0, 4 testes verdes no Supabase local (CA-M001-02).
- `tool/check_env.dart` recusou uma chave `sb_secret_` fictícia (código 1). Nos pacotes já gerados (sem novo build), a busca achou só a constante de prefixo do pacote `supabase`, sem chave e sem conexão do banco (CA-M001-03).
- GitHub Actions: execução 52214402800 com sucesso em `check`; `ios` ignorado, ainda nunca executado. A execução 52213873733 reprovou em "Testes", como esperado.
- CA-M001-01 e CA-M001-04: verificação manual **informada pelo usuário**, que confirmou Android e iOS em 28/12/2026. Modelo e versão dos aparelhos não informados.
