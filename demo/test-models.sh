#!/usr/bin/env bash
# Non-interactive health check for every model included in the demo pack.
set -euo pipefail

DEMO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DEMO_DIR"

STEPS="${STEPS:-12}"
TEMP=0.8
TOPP=0.9

die() { echo "ERROR: $*" >&2; exit 1; }

[[ -x ./run ]] || die "No está ./run. En esta carpeta ejecutá: make"

run_test() {
  local key="$1" label="$2" model="$3" tok="$4" prompt="$5"
  local stderr_file output rc tok_s
  stderr_file="$(mktemp)"

  printf '%-24s ' "$label"
  set +e
  output="$(./run "$model" -z "$tok" -t "$TEMP" -p "$TOPP" -n "$STEPS" -i "$prompt" 2>"$stderr_file")"
  rc=$?
  set -e

  tok_s="$(grep -oE 'achieved tok/s: [0-9.]+' "$stderr_file" 2>/dev/null | tail -1 | awk '{print $3}')"
  rm -f "$stderr_file"

  if [[ "$rc" -ne 0 || -z "$output" ]]; then
    echo "FALLÓ"
    return 1
  fi

  if [[ -n "$tok_s" ]]; then
    echo "OK (${tok_s} tok/s)"
  else
    echo "OK"
  fi
}

echo "TinyStories demo — comprobación de modelos ($STEPS pasos)"
echo "-------------------------------------------------------"

failed=0
run_test en_260k "English small (~260K)" "models/en_260k.bin" "models/en_260k_tok.bin" "Once upon a time" || failed=1
run_test es_260k "Español chico (~260K)" "models/es_260k.bin" "models/es_260k_tok.bin" "Había una vez" || failed=1
run_test en_15M "English large (~15M)" "models/en_15M.bin" "models/en_15M_tok.bin" "Once upon a time" || failed=1
run_test es_15M "Español grande (~7M)" "models/es_15M.bin" "models/es_15M_tok.bin" "Había una vez" || failed=1

echo
if [[ "$failed" -eq 0 ]]; then
  echo "Los cuatro modelos funcionaron correctamente."
else
  echo "Uno o más modelos fallaron. Revisá que el paquete esté completo."
  exit 1
fi
