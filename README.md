# Controla Fluxo 3D — aplicativo

iOS e Android. Usa o mesmo Supabase do sistema web. Regras em [`docs/sdd/constitution.md`](docs/sdd/constitution.md); specs em [`docs/sdd/index.md`](docs/sdd/index.md).

## Preparo

1. Flutter na versão de `environment.flutter` do `pubspec.yaml`; Xcode e Android SDK.
2. Repositório web ao lado deste (`../controla-fluxo-3d`), com o Supabase local no ar.
3. Criar a configuração e preencher com a chave **pública** (`sb_publishable_…`), que aparece em `npx supabase status` no repositório web:

   ```sh
   cp config/example.json config/dev.json
   flutter pub get
   ```

`config/*.json` fica fora do Git. Nunca coloque chave secreta nem conexão do banco nesses arquivos.

## Executar

```sh
tool/run.sh dev
```

| Onde roda | Endereço do Supabase local |
| --- | --- |
| Simulador iOS | `http://127.0.0.1:54321` (o do exemplo) |
| Emulador Android | `tool/run.sh dev --dart-define=SUPABASE_URL=http://10.0.2.2:54321` |
| Aparelho físico | `tool/run.sh dev --dart-define=SUPABASE_URL=http://IP-DA-MAQUINA:54321`, na mesma rede |

No iPhone físico, escolha o seu time de assinatura em `ios/Runner.xcworkspace` na primeira vez.

## Comandos

| Para | Comando |
| --- | --- |
| Conferir formato, análise e testes | `tool/check.sh` |
| Formatar | `dart format lib test tool` |
| Gerar código | `tool/gen.sh` |
| Gerar pacote | `tool/build.sh <dev\|prod> <apk\|appbundle\|ios\|ipa>` |
| Gerar ícones | `dart run flutter_launcher_icons` |

A produção usa `config/prod.json`, com o endereço `https` do projeto hospedado.

## Testes de contrato

Na máquina, contra o Supabase **local**:

```sh
test/contract/create_test_user.sh   # uma vez; grava config/contract.json
flutter test --tags contract
```

Não crie a conta de teste pelo CLI do web: o `.env` dele pode apontar para a produção.

No CI, o job `contract` usa um projeto Supabase **hospedado só para teste**, nunca o de produção. As migrations dele são aplicadas pelo repositório web. PR vindo de fork não roda esse job.

Preparo, uma vez (a chave secreta fica só na sua máquina):

```sh
SUPABASE_TEST_URL=https://PROJETO-DE-TESTE.supabase.co SUPABASE_TEST_SECRET_KEY=sb_secret_... \
  test/contract/create_test_user.sh
gh secret set SUPABASE_TEST_ACCOUNTS < config/contract.json
gh secret set SUPABASE_TEST_URL              # o mesmo endereço
gh secret set SUPABASE_TEST_PUBLISHABLE_KEY  # sb_publishable_...
```

## Goldens

As imagens em `test/**/goldens/` valem no macOS. Depois de uma mudança de layout aprovada:

```sh
flutter test --update-goldens --tags golden
```
