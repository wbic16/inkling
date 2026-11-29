#!/bin/sh
# transcribe.sh <audio.wav> <out.json>
# Uniform whisper.cpp wrapper: lives in ~/whisper/ on each node.
set -eu
if [ $# -ne 2 ]; then
  echo "usage: transcribe.sh <audio.wav> <out.json>" >&2
  exit 2
fi
AUDIO=$1
OUT=$2
BIN="$HOME/whisper/whisper-cli"
MODEL="$HOME/whisper/ggml-base.en.bin"
if [ ! -x "$BIN" ]; then
  echo "transcribe.sh: missing or non-executable binary: $BIN" >&2
  exit 1
fi
if [ ! -f "$MODEL" ]; then
  echo "transcribe.sh: missing model: $MODEL" >&2
  exit 1
fi
if [ ! -f "$AUDIO" ]; then
  echo "transcribe.sh: missing audio file: $AUDIO" >&2
  exit 1
fi
# Portable DL build: the binary's RUNPATH points at the hub build tree,
# so resolve libwhisper/libggml and the ggml CPU backend modules from
# ~/whisper itself (they are installed alongside the binary).
LD_LIBRARY_PATH="$HOME/whisper${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export LD_LIBRARY_PATH
TMPBASE=$(mktemp -u "${TMPDIR:-/tmp}/whisper-transcribe.XXXXXX")
# whisper-cli writes <tmpbase>.json with -oj -of <tmpbase>
"$BIN" -m "$MODEL" -f "$AUDIO" -l en -oj -of "$TMPBASE"
if [ ! -f "$TMPBASE.json" ]; then
  echo "transcribe.sh: whisper-cli produced no JSON at $TMPBASE.json" >&2
  exit 1
fi
mv "$TMPBASE.json" "$OUT"
