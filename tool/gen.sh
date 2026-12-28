#!/bin/sh
# Gera o código (injeção, freezed e JSON).
set -eu
cd "$(dirname "$0")/.."
dart run build_runner build
