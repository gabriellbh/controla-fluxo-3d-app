#!/bin/sh
# Formato, análise (aviso é falha) e testes sem a marca `contract`.
set -eu
cd "$(dirname "$0")/.."
dart format --output=none --set-exit-if-changed $(git ls-files -co --exclude-standard lib test tool | grep '\.dart$' | grep -vE '\.(g|freezed|config)\.dart$')
flutter analyze --fatal-infos --fatal-warnings
flutter test --exclude-tags contract
