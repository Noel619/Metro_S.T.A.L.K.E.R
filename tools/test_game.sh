#!/usr/bin/env bash
# Cada archivo arranca con sus propias autocargas, cachés y árbol de escenas.
# Con argumentos se conserva el filtro de tests/run_tests.gd.
set -euo pipefail
cd "$(dirname "$0")/.."
engine="${GODOT:-godot}"
log="$(mktemp)"
trap 'rm -f "$log"' EXIT
total=0
run_group() {
    "$engine" --headless --path . --fixed-fps 60 -s tests/run_tests.gd -- "$@" 2>&1 | tee "$log"
    if grep -Eq 'SCRIPT ERROR:|^ERROR:|ObjectDB instances were leaked' "$log"; then
        echo 'Godot detectó errores durante la ejecución o al salir.' >&2
        return 1
    fi
    count="$(awk '/^[0-9]+ tests, 0 fallos\./ {print $1}' "$log")"
    [[ "${count:-0}" -gt 0 ]]
    total=$((total+count))
}
if (( $# )); then
    run_group "$@"
else
    for path in tests/unit/test_*.gd; do
        run_group "${path##*/}"
    done
fi
echo "Total verificado: $total pruebas."
