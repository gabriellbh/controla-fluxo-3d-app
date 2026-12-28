#!/bin/sh
# Gera o pacote. Uso: tool/build.sh <dev|prod> <apk|appbundle|ios|ipa> [opções]
set -eu
cd "$(dirname "$0")/.."
usage="Uso: tool/build.sh <dev|prod> <apk|appbundle|ios|ipa> [opções]"
env=${1:?"$usage"}
target=${2:?"$usage"}
shift 2
dart run tool/check_env.dart "$env"
exec flutter build "$target" --flavor "$env" --dart-define-from-file="config/$env.json" "$@"
