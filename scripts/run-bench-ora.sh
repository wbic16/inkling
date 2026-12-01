#!/bin/bash
# run-bench-ora.sh — Ora bench legs (EE 1959, 2026-12-01).
#
# Why a separate script instead of extending scripts/run-bench.sh:
# run-bench.sh drives bench/bench.py, whose server binary is hard-coded
# (~/llama-bin/cpu/llama-server, the fleet CPU build) and whose legs are
# loop-count variants of the fleet GGUFs. The Ora legs need the b12858
# build on plain-view and have no loop-count axis, so they do not fit that
# harness from the repo alone. This script runs llama-bench-style legs
# against the selected Ora quant instead, through model-select.sh.
#
# Recorded numbers (the legs below re-measure speed on a live node; these
# are the Phase 2 / EE 1957 measurements of record — see ORA-SWITCH.md):
#   Phase 2, loaded node:  2.6bpw 4.94 tok/s, 2.4bpw 5.13 tok/s
#                          (HIP reader litmus, unloaded: 255.60 ms/token)
#   DSpark on b12858, loaded: code 7.50 tok/s, 69.5% acceptance, +56%;
#                          prose 6.33 tok/s, 58.1% acceptance, +31%
#   Concurrency (EE 1957, contended, -c 8192, temp 0, 64 tok/stream):
#     ora 2.6: 1 slot 3.16 agg / 2 slots 4.94 agg / 4 slots 7.86 agg
#     ora 2.4: 1 slot 5.63 agg / 2 slots 8.36 agg / 4 slots 12.44 agg
#
# Usage: run-bench-ora.sh [n-prompt n-gen]   (defaults 512 128)
# Selection: INKLING_QUANT=2.6|2.4 via model-select.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
eval "$("$HERE/model-select.sh")" || exit 1
[ "$INKLING_BACKEND" = "ora-gguf" ] || { echo "run-bench-ora: INKLING_BACKEND must be ora-gguf" >&2; exit 2; }
BIN=$(dirname "$INKLING_LLAMA_SERVER")
NP="${1:-512}"
NG="${2:-128}"
echo "run-bench-ora: model=$INKLING_MODEL_PATH quant=$INKLING_QUANT pp$NP tg$NG host=$(hostname) loadavg=$(cat /proc/loadavg)"
LD_LIBRARY_PATH="$BIN" "$BIN/llama-bench" -m "$INKLING_MODEL_PATH" -p "$NP" -n "$NG" --n-gpu-layers 99
echo "run-bench-ora: plain leg done; DSpark leg (draft-dflash, b12858+ only):"
LD_LIBRARY_PATH="$BIN" "$BIN/llama-bench" -m "$INKLING_MODEL_PATH" -p "$NP" -n "$NG" --n-gpu-layers 99 \
  --spec-type draft-dflash --spec-draft-model "$INKLING_DSPARK_PATH" 2>&1 || \
  echo "run-bench-ora: llama-bench on this build may not accept speculative flags; DSpark speed of record is the Phase 2 server measurement in the header and ORA-SWITCH.md"
