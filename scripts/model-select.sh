#!/bin/bash
# model-select.sh — the inkling backend CHOICE surface (EE 1959, 2026-12-01).
#
# Will's direction (2026-12-01 11:33 CST): "make both available. let the
# inklings choose for their own purposes as needed." This script is that
# choice: selection, not assignment. Nothing here switches any fleet seat;
# a caller sets the variables for one invocation (per request / per session)
# and gets the concrete backend that invocation resolves to.
#
# Contract:
#   model-select.sh                 print shell-evaluable KEY=VALUE lines
#                                   describing the resolved backend.
#   model-select.sh -- <cmd...>     export the same variables, then exec
#                                   <cmd...> with them in its environment.
#
# Selection variables:
#   INKLING_BACKEND   ora-gguf | lamq        (default: ora-gguf)
#   INKLING_QUANT     2.6 | 2.4              (default: 2.6; ora-gguf only)
#
# Path overrides (defaults are the canonical plain-view paths):
#   INKLING_MODELS_DIR    Ora GGUF directory
#   INKLING_LLAMA_BIN     llama.cpp b12858 build bin directory
#   INKLING_LAMQ_ARTIFACT LAMQ packed artifact
#   INKLING_LAMQ_READER   LAMQ HIP reader binary (forward_hip)
#   INKLING_LAMQ_PARITY   LAMQ parity fixture directory
#
# Resolved variables printed/exported:
#   INKLING_BACKEND, INKLING_QUANT (ora-gguf only),
#   INKLING_MODEL_PATH     the model/artifact the backend loads
#   ora-gguf: INKLING_LLAMA_SERVER, INKLING_SERVER_FLAGS (standard flags,
#             without DSpark/mmproj — serve-ora.sh adds those),
#             INKLING_DSPARK_PATH, INKLING_MMPROJ_PATH
#   lamq:     INKLING_LAMQ_READER, INKLING_LAMQ_ARTIFACT,
#             INKLING_LAMQ_PARITY
#             NOTE: lamq exists only on plain-view and is single-stream
#             by design (the HIP reader takes exactly --artifact/--parity/
#             --mode). There is no lamq server and no lamq concurrency.
set -u

BACKEND="${INKLING_BACKEND:-ora-gguf}"
MODELS_DIR="${INKLING_MODELS_DIR:-/home/wbic16/models/inkling-2-mini-ora-gguf}"
LLAMA_BIN="${INKLING_LLAMA_BIN:-/home/wbic16/llama-cpp-ora/build/bin}"
LAMQ_ARTIFACT="${INKLING_LAMQ_ARTIFACT:-/home/wbic16/lookatmyquant-scope/hf/inkling-5.4gb}"

print_selection() {
  case "$BACKEND" in
    ora-gguf)
      QUANT="${INKLING_QUANT:-2.6}"
      case "$QUANT" in
        2.6) MODEL="$MODELS_DIR/Inkling-2-Mini-Ora-2.6bpw.gguf" ;;
        2.4) MODEL="$MODELS_DIR/Inkling-2-Mini-Ora-2.4bpw.gguf" ;;
        *) echo "model-select: unknown INKLING_QUANT '$QUANT' (want 2.6 or 2.4)" >&2; return 2 ;;
      esac
      cat <<EOF
INKLING_BACKEND=ora-gguf
INKLING_QUANT=$QUANT
INKLING_MODEL_PATH=$MODEL
INKLING_LLAMA_SERVER=$LLAMA_BIN/llama-server
INKLING_SERVER_FLAGS=--host\ 127.0.0.1\ --port\ ${INKLING_PORT:-8090}\ -c\ 8192\ --n-gpu-layers\ 99
INKLING_DSPARK_PATH=$MODELS_DIR/dspark-Inkling-2-Mini-Q8_0.gguf
INKLING_MMPROJ_PATH=$MODELS_DIR/mmproj-Inkling-2-Mini-BF16.gguf
EOF
      ;;
    lamq)
      cat <<EOF
INKLING_BACKEND=lamq
INKLING_MODEL_PATH=$LAMQ_ARTIFACT
INKLING_LAMQ_ARTIFACT=$LAMQ_ARTIFACT
INKLING_LAMQ_READER=${INKLING_LAMQ_READER:-/home/wbic16/lamq-reader/reader/build-hip/forward_hip}
INKLING_LAMQ_PARITY=${INKLING_LAMQ_PARITY:-/home/wbic16/lamq-parity}
INKLING_LAMQ_NOTE='lamq exists only on plain-view; single-stream by design (no server, no concurrency)'
EOF
      ;;
    *)
      echo "model-select: unknown INKLING_BACKEND '$BACKEND' (want ora-gguf or lamq)" >&2
      return 2
      ;;
  esac
}

if [ "${1:-}" = "--" ]; then
  shift
  [ $# -ge 1 ] || { echo "model-select: -- needs a command" >&2; exit 2; }
  eval "$(print_selection)" || exit 2
  export INKLING_BACKEND INKLING_QUANT INKLING_MODEL_PATH INKLING_LLAMA_SERVER \
         INKLING_SERVER_FLAGS INKLING_DSPARK_PATH INKLING_MMPROJ_PATH \
         INKLING_LAMQ_ARTIFACT INKLING_LAMQ_READER INKLING_LAMQ_PARITY INKLING_LAMQ_NOTE
  exec "$@"
fi

print_selection
