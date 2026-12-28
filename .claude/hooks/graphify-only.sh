#!/bin/bash
# Hook PreToolUse (matcher Bash) do agent spec-flutter-planner.
# Permite SOMENTE: graphify query|path|explain. Qualquer outra coisa é bloqueada (exit 2).
# Falha fechado: sem jq ou sem comando legível, bloqueia.
command -v jq >/dev/null 2>&1 || { echo "Bloqueado: jq ausente, não foi possível validar o comando." >&2; exit 2; }
cmd=$(jq -r '.tool_input.command // empty') || exit 2
[ -n "$cmd" ] || { echo "Bloqueado: comando vazio ou ilegível." >&2; exit 2; }
# Sem encadeamento, pipes, redirecionamento, substituição, quebra de linha ou expansão.
if printf '%s' "$cmd" | grep -q '[;&|`$()<>\\]' || [[ "$cmd" == *$'\n'* ]]; then
  echo "Bloqueado: operadores de shell não são permitidos. Use apenas 'graphify query|path|explain \"...\"'." >&2
  exit 2
fi
if [[ "$cmd" =~ ^graphify[[:space:]]+(query|path|explain)([[:space:]]|$) ]]; then
  exit 0
fi
echo "Bloqueado: este agent só pode rodar 'graphify query', 'graphify path' ou 'graphify explain'." >&2
exit 2
