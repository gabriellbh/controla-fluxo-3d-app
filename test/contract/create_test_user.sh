#!/bin/sh
# Cria a conta dos testes de contrato no Supabase LOCAL do repositório web e
# grava o acesso em config/contract.json (fora do Git).
# Uso: test/contract/create_test_user.sh [caminho do repositório web]
#
# Não use o CLI do web para isto: o .env dele pode apontar para a produção.
# A chave secreta local é lida na hora e não é gravada em lugar nenhum.
set -eu
cd "$(dirname "$0")/../.."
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

email="contract-$(date +%s)@example.test"
password=$(openssl rand -hex 16)

# Os cabeçalhos vão pela entrada padrão, para a chave não aparecer no `ps`.
call() {
  printf 'apikey: %s\nAuthorization: Bearer %s\n' "$secret" "$secret" |
    curl -sSf -H @- -H 'Content-Type: application/json' -d "$2" "$url$1"
}

id=$(call /auth/v1/admin/users \
  "{\"email\":\"$email\",\"password\":\"$password\",\"email_confirm\":true}" |
  sed -n 's/^{"id":"\([^"]*\)".*/\1/p')
[ -n "$id" ] || { echo "Não foi possível criar a conta." >&2; exit 1; }
call /rest/v1/profiles "{\"id\":\"$id\",\"name\":\"Contract Test\"}" >/dev/null

mkdir -p config
printf '{\n  "email": "%s",\n  "password": "%s"\n}\n' "$email" "$password" > config/contract.json
echo "Conta $email criada no Supabase local."
