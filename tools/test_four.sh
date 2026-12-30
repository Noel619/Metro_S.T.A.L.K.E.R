#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
pids=()
for role in --host --join=127.0.0.1 --join=127.0.0.1 --join=127.0.0.1; do
    "${GODOT:-godot}" --headless --path . -s tests/net/net_four.gd -- "$role" &
    pids+=("$!")
    sleep 2
done
status=0
for pid in "${pids[@]}"; do wait "$pid" || status=1; done
exit "$status"
