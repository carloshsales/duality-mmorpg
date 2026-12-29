#!/usr/bin/env bash
# Headless test runner for the Godot client. Usage: bash tools/test.sh
#
# Finds Godot through GODOT_BIN, or the default install of this machine
# (C:\godot, in WSL and Windows notations, since bash here is WSL).
# Runs client-godot/tests/ and expects the line "N passou M falhou".
# Exit code: 0 when nothing failed, non-zero otherwise (2 when it could not run).
set -u

DEFAULT_GODOT_WSL="/mnt/c/godot/Godot_v4.8-stable_win64_console.exe"
DEFAULT_GODOT_WIN="C:/godot/Godot_v4.8-stable_win64_console.exe"

if [ -n "${GODOT_BIN:-}" ]; then
  GODOT="$GODOT_BIN"
elif [ -f "$DEFAULT_GODOT_WSL" ]; then
  GODOT="$DEFAULT_GODOT_WSL"
else
  GODOT="$DEFAULT_GODOT_WIN"
fi

if ! command -v "$GODOT" >/dev/null 2>&1 && [ ! -f "$GODOT" ]; then
  echo "ERRO: Godot nao encontrado em '$GODOT'." >&2
  echo "Defina GODOT_BIN com o caminho do executavel do Godot 4.8." >&2
  exit 2
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ ! -f "$ROOT/client-godot/project.godot" ]; then
  echo "ERRO: projeto nao encontrado em '$ROOT/client-godot'." >&2
  exit 2
fi

cd "$ROOT" || exit 2

LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT

"$GODOT" --headless --path client-godot --script res://tests/run_tests.gd 2>&1 | tee "$LOG"
STATUS="${PIPESTATUS[0]}"

if ! grep -Eq '^[0-9]+ passou [0-9]+ falhou[[:space:]]*$' "$LOG"; then
  echo "ERRO: o runner nao imprimiu o resumo (Godot saiu com codigo $STATUS)." >&2
  exit 2
fi

exit "$STATUS"
