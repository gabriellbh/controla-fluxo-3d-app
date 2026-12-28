#!/bin/sh
# Abre o aplicativo. Uso: tool/run.sh <dev|prod> [opções do flutter run]
set -eu
cd "$(dirname "$0")/.."
env=${1:?"Uso: tool/run.sh <dev|prod> [opções]"}
shift
dart run tool/check_env.dart "$env"
exec flutter run --flavor "$env" --dart-define-from-file="config/$env.json" "$@"
