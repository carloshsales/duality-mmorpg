#!/usr/bin/env bash
set -u

# Runner de testes headless (Godot 4.8). Uso: bash tools/test.sh
# Requer GODOT_BIN apontando para o executável do Godot.

if [ -z "${GODOT_BIN:-}" ]; then
  echo "ERRO: GODOT_BIN nao definido. Defina GODOT_BIN com o caminho do executavel Godot 4.8." >&2
  exit 1
fi

if [ ! -x "$GODOT_BIN" ] && [ ! -f "$GODOT_BIN" ]; then
  echo "ERRO: GODOT_BIN nao aponta para um executavel existente: $GODOT_BIN" >&2
  exit 1
fi

"$GODOT_BIN" --headless --path client-godot --script res://tests/run_all.gd
exit $?
