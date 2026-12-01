#!/bin/bash
# serve-ora.sh — serve the selected Ora quant on plain-view (EE 1959, 2026-12-01).
#
# Selection comes from model-select.sh: INKLING_QUANT=2.6|2.4 (default 2.6).
# The server is the llama.cpp b12858 build (~/llama-cpp-ora/build/bin);
# DSpark requires b12858+ and is ON by default — it is the proven Phase 2
# configuration. Launch follows the Phase 2 pattern exactly: sudo -n
# (wbic16 lacks the render group on plain-view), LD_LIBRARY_PATH pointed
# at the build's bin dir, health-polled on /health.
#
# Usage:
#   serve-ora.sh [--port N] [--ctx N] [--no-dspark] [--mmproj] [--log FILE]
#   serve-ora.sh --stop [--port N]
# Starts the server detached, waits for health, prints SERVE_READY, exits.
# --stop kills the server on the port (Phase 2 pkill pattern) and confirms
# the port is free.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
PORT="${INKLING_PORT:-8090}"
CTX=8192
DSPARK=1
MMPROJ=0
STOP=0
LOG=""
while [ $# -gt 0 ]; do
  case "$1" in
    --port) PORT="$2"; shift 2 ;;
    --ctx) CTX="$2"; shift 2 ;;
    --no-dspark) DSPARK=0; shift ;;
    --mmproj) MMPROJ=1; shift ;;
    --stop) STOP=1; shift ;;
    --log) LOG="$2"; shift 2 ;;
    *) echo "serve-ora: unknown arg $1" >&2; exit 2 ;;
  esac
done
export INKLING_PORT="$PORT"
export NO_PROXY=127.0.0.1
unset http_proxy https_proxy HTTP_PROXY HTTPS_PROXY

if [ "$STOP" = 1 ]; then
  sudo -n pkill -f "llama-server.*--port $PORT" 2>/dev/null; sleep 3
  if curl -s --noproxy '*' --max-time 3 "http://127.0.0.1:$PORT/health" >/dev/null 2>&1; then
    echo "serve-ora: server still answering on port $PORT" >&2; exit 1
  fi
  echo "PORT_FREE_CONFIRMED port=$PORT"
  exit 0
fi

eval "$("$HERE/model-select.sh")" || exit 1
[ "$INKLING_BACKEND" = "ora-gguf" ] || { echo "serve-ora: INKLING_BACKEND=$INKLING_BACKEND — serve-ora only serves ora-gguf; lamq is a single-stream reader, see model-select.sh" >&2; exit 2; }
BIN=$(dirname "$INKLING_LLAMA_SERVER")
LOG="${LOG:-/tmp/serve-ora-${INKLING_QUANT}-$PORT.log}"

EXTRA=""
if [ "$DSPARK" = 1 ]; then
  EXTRA="--spec-type draft-dflash --spec-draft-model $INKLING_DSPARK_PATH"
fi
if [ "$MMPROJ" = 1 ]; then
  EXTRA="$EXTRA --mmproj $INKLING_MMPROJ_PATH"
fi

echo "serve-ora: model=$INKLING_MODEL_PATH quant=$INKLING_QUANT dspark=$DSPARK mmproj=$MMPROJ port=$PORT ctx=$CTX log=$LOG"
sudo -n pkill -f "llama-server.*--port $PORT" 2>/dev/null; sleep 2
sudo -n env LD_LIBRARY_PATH="$BIN" "$INKLING_LLAMA_SERVER" \
  --host 127.0.0.1 --port "$PORT" -m "$INKLING_MODEL_PATH" \
  -c "$CTX" --n-gpu-layers 99 $EXTRA > "$LOG" 2>&1 &
for i in $(seq 1 90); do
  sleep 2
  if curl -s --noproxy '*' "http://127.0.0.1:$PORT/health" 2>/dev/null | grep -q '"ok"'; then
    echo "SERVE_READY port=$PORT model=$INKLING_MODEL_PATH"
    exit 0
  fi
  if ! sudo -n pgrep -f "llama-server.*--port $PORT" >/dev/null; then
    echo "serve-ora: server process gone; log tail:" >&2; tail -20 "$LOG" >&2; exit 1
  fi
done
echo "serve-ora: health timeout; log tail:" >&2; tail -20 "$LOG" >&2
exit 1
