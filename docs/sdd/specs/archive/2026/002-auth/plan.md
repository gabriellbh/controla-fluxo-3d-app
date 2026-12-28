# 002 — Plano técnico

[Spec](spec.md) · [Tarefas](tasks.md)

## 1. Pacotes novos

| Pacote | Uso |
| --- | --- |
| `flutter_secure_storage` | sessão |
| `shared_preferences` | só a marca de "já aberto depois de instalar", que não é dado sensível |

## 2. Estrutura

```text
lib/infrastructure/session/secure_session_storage.dart, install_guard.dart, local_data.dart
lib/core/open_forms.dart
lib/features/auth/domain/     account.dart, auth_repository.dart, password_rules.dart, check_access.dart
lib/features/auth/data/       auth_datasource.dart, profile_dto.dart, auth_repository_impl.dart
lib/features/auth/presentation/
    session_cubit.dart        estado global
    login/, password/, session_expired/, splash_page.dart
lib/app/more/more_page.dart
```

## 3. Domínio

- `Account { id, name, email }`.
- `AuthRepository`: `currentSession`, `findProfile(id)`, `signIn`, `signOut`, `changePassword(current, next)`, `events`.
- `CheckAccess` é caso de uso, porque junta sessão e perfil. Devolve:

| Resultado | Quando |
| --- | --- |
| `signedOut` | sem sessão |
| `active(account)` | perfil encontrado |
| `unverified(account)` | sessão válida e falha de rede (RN-M002-02) |
| `revoked` | o banco respondeu sem o perfil |

- `password_rules.dart`: validações da §5 da spec, em funções puras. O limite de 72 é em bytes UTF-8.

O nome só vem do banco. Em `unverified` sem nome em memória, a tela mostra o e-mail da sessão.

## 4. Sessão

- `SecureSessionStorage` implementa o armazenamento local do `supabase_flutter`. iOS: acesso após o primeiro desbloqueio, **só neste aparelho**. Android: armazenamento cifrado, com `allowBackup="false"` da 001.
- Leitura do armazenamento seguro que falhe (chave perdida no Android) apaga o conteúdo e trata como sem sessão, sem travar a abertura.
- `InstallGuard` roda antes de iniciar o Supabase: sem a marca em `shared_preferences`, apaga a sessão guardada e grava a marca (RN-M002-04).
- O Supabase é iniciado sem leitura de sessão por link.

## 5. Estado global

`SessionCubit`, único e criado em `app/`:

```text
checking → signedOut(notice?) | signedIn(account, verified) | expired(account)
```

- Reage aos eventos do Auth e ao `AppError.sessionExpired`, que os repositórios publicam em `SessionSignals`.
- Ao voltar do segundo plano, refaz `CheckAccess`. Se passar de `unverified` para `active`, atualiza o nome.
- `expired` só ocorre se `OpenForms` tiver formulário registrado; sem isso, vira `signedOut` com aviso (RF-M002-09).
- `OpenForms` é um registro em `core/`: o formulário se inscreve ao abrir e informa se foi alterado. A 003 o reutiliza.
- `signOut`: pede a saída com escopo local, ignora falha de rede, chama `LocalData.clear()` e emite `signedOut`.
- `LocalData.clear()`: imagens em cache, pasta temporária do aplicativo e os itens que cada spec registrar, como rascunhos na 003.
- **Memória:** ao mudar de conta, a árvore abaixo do roteador é recriada com chave igual ao `id` da conta, e os BLoCs de tela morrem com ela. Repositório não guarda dado em memória.

## 6. Navegação

- `redirect` do `go_router`, escutando o `SessionCubit`: `checking` mostra a abertura; sem sessão, só `/login`; com sessão, `/login` leva a `/`. Até a 003, `/` leva a `/more`.
- `expired` **não** redireciona: a folha abre sobre a tela atual, e a rota continua montada.
- A tela de conexão da 001 deixa de ser a inicial. O estado "fora do ar" passa a aparecer na abertura sem sessão e no login.

## 7. Troca de senha (PM2)

1. Verificar se `UserAttributes`, na versão instalada, aceita a senha atual.
2. Se aceitar, usar `updateUser`. Se não, chamar `PUT /auth/v1/user` pelo cliente HTTP da 001, com `password` e `current_password`, e passar o erro por `mapError`.
3. É gravação: não repete. Em `unknownResult`, a mensagem é "Não sabemos se a senha foi trocada. Saia e entre com a nova para conferir."

O teste de contrato confere que a senha atual errada é **recusada pelo servidor**. Se o servidor local aceitar sem a atual, parar e registrar como pendência para o web.

## 8. Formulários

`LoginCubit`, `ChangePasswordCubit` e `ReauthCubit`, com estado imutável, erro por campo e bloqueio durante o envio. `AutofillGroup` com `username`, `password` e `newPassword`; o preenchimento é confirmado só em caso de sucesso. A folha de sessão expirada confere que o `id` da conta é o mesmo antes de fechar.

## 9. Testes

| Prova | Tipo |
| --- | --- |
| Regras de senha, `CheckAccess`, `InstallGuard` | unitário |
| `SessionCubit`: todos os caminhos, inclusive rede que falha | bloc |
| Telas, redirecionamento, folha com digitado mantido, nada acessível após sair | widget |
| Login, recusa igual nos três casos, perfil ausente, troca de senha | contrato |
| Reabrir em modo avião, gerenciador de senha | manual, no Android; no iOS, não verificado |
| Reinstalar no iOS (CA-M002-07, PM3) | adiado em 28/12/2026, fora desta entrega ([spec §8](spec.md#8-critérios-de-aceite)) |

## 10. Riscos

| Risco | Resposta |
| --- | --- |
| Conta desativada recebe lista vazia, sem erro | O perfil é a fonte; nenhuma tela trata lista vazia como perda de acesso. |
| Conta desativada volta a parecer ativa por falha de rede | `unverified` não mostra dado novo, e a próxima conferência decide. |
| O simulador não reproduz o armazenamento do iPhone | PM3 só vale conferida em aparelho real. Adiada pelo usuário em 28/12/2026, sem verificação; será cobrada na M015 (spec §9). |
