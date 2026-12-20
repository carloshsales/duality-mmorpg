#!/usr/bin/env bash
set -u

# Runner de testes headless (Godot 4.8). Uso: bash tools/test.sh
# Requer GODOT_BIN apontando para o executavel do Godot 4.8.

if [ -z "${GODOT_BIN:-}" ]; then
  echo "ERRO: GODOT_BIN nao definido. Defina GODOT_BIN com o caminho do executavel Godot 4.8." >&2
  exit 1
fi

if [ ! -x "$GODOT_BIN" ] && [ ! -f "$GODOT_BIN" ]; then
  echo "ERRO: GODOT_BIN nao aponta para um arquivo existente: $GODOT_BIN" >&2
  exit 1
fi

# Raiz do repositorio (pasta acima de tools/), para rodar de qualquer diretorio.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

if [ ! -f "$ROOT/client-godot/tests/run_all.gd" ]; then
  echo "ERRO: runner ausente: $ROOT/client-godot/tests/run_all.gd (rode a task D0 primeiro)" >&2
  exit 1
fi

cd "$ROOT" || exit 1

"$GODOT_BIN" --headless --path client-godot --script res://tests/run_all.gd
exit $?