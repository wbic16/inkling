#!/bin/sh
# install-node.sh <dist-source-dir>
# Run ON a node. Copies the whisper distribution into ~/whisper/ and
# runs the verification transcription of the bundled test clip.
set -eu
if [ $# -ne 1 ]; then
  echo "usage: install-node.sh <dist-source-dir>" >&2
  exit 2
fi
SRC=$1
if [ ! -d "$SRC" ]; then
  echo "install-node.sh: dist source dir not found: $SRC" >&2
  exit 1
fi
mkdir -p "$HOME/whisper"
for f in whisper-cli ggml-base.en.bin transcribe.sh test.wav expected.txt VERSION.txt; do
  if [ ! -f "$SRC/$f" ]; then
    echo "install-node.sh: missing $SRC/$f" >&2
    exit 1
  fi
  cp "$SRC/$f" "$HOME/whisper/$f"
done
# Portable DL build runtime libraries (libwhisper/libggml + CPU backend
# variants), if the dist carries them: the binary needs them alongside it.
for so in "$SRC"/lib*.so*; do
  if [ -f "$so" ]; then
    cp "$so" "$HOME/whisper/"
  fi
done
chmod +x "$HOME/whisper/whisper-cli" "$HOME/whisper/transcribe.sh"
echo "installed to $HOME/whisper from $SRC"
ls -l "$HOME/whisper"
echo "running verification: time ~/whisper/transcribe.sh ~/whisper/test.wav ~/whisper/test-out.json"
time "$HOME/whisper/transcribe.sh" "$HOME/whisper/test.wav" "$HOME/whisper/test-out.json"
echo "test JSON: $HOME/whisper/test-out.json"
cat "$HOME/whisper/test-out.json"
