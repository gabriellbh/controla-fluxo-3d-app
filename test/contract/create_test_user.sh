#!/bin/sh
# Cria as contas dos testes de contrato e grava o acesso em config/contract.json
# (fora do Git).
# Uso, no Supabase LOCAL: test/contract/create_test_user.sh [repositório web]
# Uso, no projeto de TESTE hospedado, uma vez e na sua máquina:
#   SUPABASE_TEST_URL=... SUPABASE_TEST_SECRET_KEY=... test/contract/create_test_user.sh
#
# Não use o CLI do web para isto: o .env dele pode apontar para a produção.
# A chave secreta não é gravada em lugar nenhum nem vai para o GitHub.
set -eu
cd "$(dirname "$0")/../.."

if [ -n "${SUPABASE_TEST_URL:-}" ]; then
  url=${SUPABASE_TEST_URL%/}
  secret=${SUPABASE_TEST_SECRET_KEY:-}
  [ -n "$secret" ] || { echo "Informe SUPABASE_TEST_SECRET_KEY." >&2; exit 1; }
else
  web=${1:-../controla-fluxo-3d}
  status=$(cd "$web" && npx --no-install supabase status -o env 2>/dev/null)
  value() { printf '%s\n' "$status" | sed -n "s/^$1=\"\{0,1\}\([^\"]*\)\"\{0,1\}\$/\1/p"; }
  url=$(value API_URL)
  secret=$(value SECRET_KEY)
  case "$url" in
    http://127.0.0.1:* | http://localhost:*) ;;
    *) echo "Recusado: o Supabase encontrado não é local ($url)." >&2; exit 1 ;;
  esac
  [ -n "$secret" ] || { echo "Supabase local parado?" >&2; exit 1; }
fi

stamp=$(date +%s)
password=$(openssl rand -hex 16)

# Os cabeçalhos vão pela entrada padrão, para a chave não aparecer no `ps`.
call() {
  printf 'apikey: %s\nAuthorization: Bearer %s\n' "$secret" "$secret" |
    curl -sSf -H @- -H 'Content-Type: application/json' -d "$2" "$url$1"
}

# create <email> <status do perfil> [duração do banimento]
create() {
  ban=${3:+,\"ban_duration\":\"$3\"}
  id=$(call /auth/v1/admin/users \
    "{\"email\":\"$1\",\"password\":\"$password\",\"email_confirm\":true$ban}" |
    sed -n 's/^{"id":"\([^"]*\)".*/\1/p')
  [ -n "$id" ] || { echo "Não foi possível criar a conta $1." >&2; exit 1; }
  call /rest/v1/profiles \
    "{\"id\":\"$id\",\"name\":\"Contract Test\",\"status\":\"$2\"}" >/dev/null
  echo "Conta $1 criada em $url."
}

email="contract-$stamp@example.test"
password_email="contract-password-$stamp@example.test"
disabled_email="contract-disabled-$stamp@example.test"
revoked_email="contract-revoked-$stamp@example.test"

create "$email" active
create "$password_email" active
# Como o `user disable` do web: perfil desativado e usuário banido.
create "$disabled_email" disabled 876000h
# Só o perfil desativado: o login passa e o acesso é negado pelo perfil.
create "$revoked_email" disabled

mkdir -p config
cat > config/contract.json <<JSON
{
  "email": "$email",
  "password": "$password",
  "passwordEmail": "$password_email",
  "disabledEmail": "$disabled_email",
  "revokedEmail": "$revoked_email"
}
JSON
