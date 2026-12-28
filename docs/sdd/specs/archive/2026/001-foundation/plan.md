# 001 — Plano técnico

[Spec](spec.md) · [Tarefas](tasks.md) · Decisões em [architecture.md](../../../../project/architecture.md)

## 1. Situação atual

O repositório tem só `docs/`, `.claude/`, `README.md` e um `.gitignore` que é o do **SDK** do Flutter, não o de um aplicativo. Ele ignora `*.lock` (o `pubspec.lock` ficaria de fora), `version` e o `gradlew`. É substituído.

Na máquina: Flutter 3.47.8, Dart 3.13.7, Docker e o Supabase local do repositório web em execução, na porta 54321.

## 2. Pacotes

| Pacote | Uso |
| --- | --- |
| `supabase_flutter` | dados e login |
| `http` | cliente com tempo limite, passado ao Supabase |
| `flutter_bloc`, `get_it`, `injectable`, `go_router` | base da arquitetura |
| `decimal` | contas, só em `core/decimal_math.dart` |
| `freezed_annotation`, `json_annotation` | entidades e linhas do banco |
| dev: `build_runner`, `freezed`, `json_serializable`, `injectable_generator`, `bloc_test`, `mocktail`, `flutter_launcher_icons`, `flutter_lints` | geração, testes e ícones |

As versões são as mais novas compatíveis entre si no dia da T001 e ficam no `pubspec.lock`.

## 3. Estrutura criada

```text
config/example.json                 dev.json e prod.json fora do Git
tool/check_env.dart                 confere a configuração antes do build
tool/run.sh, build.sh, check.sh, gen.sh
lib/main.dart
lib/app/app.dart, env.dart, router.dart, injection.dart
lib/core/decimal.dart, decimal_math.dart, records.dart, log.dart
lib/core/errors/app_error.dart, error_mapper.dart
lib/infrastructure/http/timeout_client.dart, retry_read.dart
lib/infrastructure/supabase/supabase_module.dart, page.dart
lib/features/connection/domain|data|presentation/
test/, test/contract/
.github/workflows/check.yml
```

## 4. Ambientes

- **Android:** flavors `dev` e `prod`; `applicationId` `br.com.controle3d`, com `applicationIdSuffix ".dev"`. HTTP sem TLS liberado só em `android/app/src/dev/`, por `networkSecurityConfig`. `allowBackup="false"` (DA12).
- **iOS:** schemes `dev` e `prod`, com configurações `Debug`, `Profile` e `Release` de cada um. `NSAllowsLocalNetworking` só no `dev`.
- **Orientação:** só retrato, nos dois (DM12).
- **Configuração:** `APP_ENV`, `SUPABASE_URL` e `SUPABASE_PUBLISHABLE_KEY`, por `--dart-define-from-file=config/<ambiente>.json`.
- **`AppEnv.parse`** é uma função pura, usada pelo `tool/check_env.dart` e pela abertura. Recusa valor ausente, chave sem o prefixo, HTTP em `prod` e `APP_ENV` diferente do flavor.
- **Endereço local:** simulador iOS usa `127.0.0.1`; emulador Android, `10.0.2.2`; aparelho real, o IP da máquina. O exemplo explica os três.
- **Ícones:** provisórios, gerados do nome do produto, com faixa "DEV" no desenvolvimento. O design não traz ícone.

## 5. Rede e erros

- `TimeoutClient` envolve o `http.Client`: 15 s por requisição. Não repete nada. Se o cliente do Supabase tiver repetição própria, ela é desligada (DA5).
- `retryRead(fn)`: até 2 repetições, com espera de 0,5 s e 1,5 s, só para `unavailable`.
- `mapError(cause, {required Operation op})`, com `Operation.read`, `write` e `delete`:
  - `23503` vira `missingReference` em `write` e `inUse` em `delete`;
  - em `write` e `delete`, falha **antes** de conectar (nome não resolvido, conexão recusada) é `unavailable`; tempo esgotado, conexão perdida, `502` e `504` são `unknownResult` (DA6);
  - na dúvida entre os dois, `unknownResult`.
- `AppError` guarda `code` e `cause`. A mensagem vem do código; `cause` nunca vai para a tela nem para o log de produção. `toString()` devolve só o código.
- `log.dart`: em produção, só o código do erro e o nome da operação.

## 6. Decimais

- `Decimal` próprio em `core/decimal.dart`: `extension type` sobre `String`, na forma canônica (`'1234.50'`). Funções `isDecimal`, `parseDecimal`, `parseFailureMessage` e `toInputText`, iguais às de `src/core/decimal.ts` do web.
- `decimal_math.dart` é o único arquivo que importa o pacote `decimal`. Operações do web: comparar, somar, subtrair, multiplicar, dividir com escala, dividir com resto, arredondar meio para cima e arredondar para cima.
- O web usa 60 algarismos de precisão e divide com escala 10 por padrão. Aqui a divisão é racional exata e só então arredondada; os testes repetem os casos de `decimalMath.test.ts`.
- **Verificação do `double`:** `test/architecture/no_double_test.dart` lê `lib/` e acusa `double`, `num`, `toDouble` e `double.parse` fora de `app/theme/`, `app/gallery/` e `shared/components/`. O mesmo teste confere as fronteiras de importação da constituição.

## 7. Paginação

Porte de `src/infrastructure/supabase/page.ts` do web:

- `fetchPage`: 20 itens, contagem exata; `PGRST103` ou lista vazia depois da primeira página devolve lista vazia e o total.
- `fetchAll`: blocos de até 1.000, avança pelo que recebeu, confere total e chaves repetidas, aceita cancelamento e falha com `dataChanged`.
- `escapeSearch`: escapa `%`, `_` e `\`; `*` vira `_`.

## 8. Conexão

`ConnectionRepository.check()` consulta `/auth/v1/health` com a chave pública. `ConnectionCubit` tem `checking`, `connected`, `unavailable` e `outdated`. A tela é a inicial até a 002. Ela não usa tabela, porque visitante não lê nada.

## 9. Integração contínua

- `check.yml` em todo envio e pull request, em Ubuntu: Flutter do `pubspec.yaml`, `pub get`, código gerado sem diferença, formato, análise e testes sem a marca `contract`; depois, pacote de desenvolvimento do Android com valores fictícios.
- Build do iOS sem assinatura, em macOS, só em pull request para `main` e por acionamento manual, porque a máquina macOS custa mais.
- Nenhum segredo é necessário nesta spec.

## 10. Testes

| Prova | Tipo |
| --- | --- |
| `AppEnv.parse`, erros, decimais, paginação, repetição | unitário |
| Tela de conexão nos cinco estados | widget |
| Decimal exato (PM1) | contrato |
| Dois aplicativos lado a lado; Supabase parado | manual |

**PM1 no contrato:** entrar com uma conta de teste criada pelo CLI do web; gravar `10.202105` e `123456789012.123456` em `material_types.default_cost_per_kg` (`numeric(18,6)`, até 999.999.999.999) e reler com `::text`. Por função: criar impressora com `create_printer` e reler; e ler `report_sold_items` com `::text`, ordem, intervalo e contagem, sobre uma venda criada no próprio teste. Tudo o que o teste cria tem nome aleatório e é removido no fim, menos venda concluída, que o banco não deixa excluir: a do teste é pendente ou cancelada, conforme a função exigir.

## 11. Riscos

| Risco | Resposta |
| --- | --- |
| PM1 falhar em `rpc` com `select` | Parar e registrar. Alternativa: chamar o PostgREST por `http`, só nessas funções. |
| A função de relatório só somar venda concluída | O teste usa o banco local e o repõe com `npm run db:reset` no web, **só com autorização do usuário**, porque apaga os dados locais. |
| Pacotes ainda incompatíveis com o Dart 3.13 | Escolher a versão compatível mais nova e registrar na T001. |
| Distinguir "não conectou" de "perdeu a resposta" variar por sistema | A dúvida vai para `unknownResult`, que é o lado seguro. |
