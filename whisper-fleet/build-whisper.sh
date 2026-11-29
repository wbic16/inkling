#!/bin/sh
# build-whisper.sh — hub build for the fleet-wide whisper.cpp install.
# Task 35.13.8/15.13.20/12.11.14, EE 1445. Run ON aletheia-core (the hub).
# CPU-only Release build; portable distribution mode preferred.
# Produces dist staging at /mnt/mirrorborn/shared/whisper-dist/ (if that
# is a real shared NFS mount) AND hub-local ~/whisper-dist/.
# Expects test.wav + expected.txt to already exist in ~/whisper-build/
# (no TTS on the hub: they are made on the hatch VM from the Crazy Wisdom
# #452 session-01r3 mp4 + its transcript and scp'd to the hub).
set -eu
cd "$HOME"
mkdir -p "$HOME/whisper-build"
cd "$HOME/whisper-build"

# 1. Clone (SSH first; https fallback for this public non-wbic16 repo)
CLONE_ROUTE=""
if [ ! -d whisper.cpp/.git ]; then
  if git clone git@github.com:ggerganov/whisper.cpp.git whisper.cpp; then
    CLONE_ROUTE="ssh git@github.com:ggerganov/whisper.cpp.git"
  else
    echo "SSH clone failed; falling back to https" >&2
    rm -rf whisper.cpp
    git clone https://github.com/ggerganov/whisper.cpp.git whisper.cpp
    CLONE_ROUTE="https https://github.com/ggerganov/whisper.cpp.git (ssh clone failed)"
  fi
else
  CLONE_ROUTE="existing clone (no clone performed this run)"
fi
echo "CLONE_ROUTE=$CLONE_ROUTE" | tee clone-route.txt
cd whisper.cpp
COMMIT=$(git rev-parse HEAD)
echo "COMMIT=$COMMIT" | tee ../commit.txt
git describe --tags --always 2>/dev/null | tee ../version-describe.txt || true

# 2. Configure: portable distribution mode preferred, plain fallback
BUILD_FLAGS=""
rm -rf build
if cmake -B build -DCMAKE_BUILD_TYPE=Release -DGGML_BACKEND_DL=ON -DGGML_CPU_ALL_VARIANTS=ON 2>../cmake-portable.err; then
  BUILD_FLAGS="-DCMAKE_BUILD_TYPE=Release -DGGML_BACKEND_DL=ON -DGGML_CPU_ALL_VARIANTS=ON"
else
  echo "portable flags rejected; falling back to plain Release" >&2
  cat ../cmake-portable.err >&2 || true
  rm -rf build
  cmake -B build -DCMAKE_BUILD_TYPE=Release
  BUILD_FLAGS="-DCMAKE_BUILD_TYPE=Release (portable flags rejected; see cmake-portable.err)"
fi
echo "BUILD_FLAGS=$BUILD_FLAGS" | tee ../build-flags.txt

# Build (hub has 16 cores; -j8 is the sane load)
cmake --build build -j 8

# Product binary: build/bin/whisper-cli (old versions: build/bin/main)
if [ -x build/bin/whisper-cli ]; then
  BIN=build/bin/whisper-cli
elif [ -x build/bin/main ]; then
  BIN=build/bin/main
else
  echo "no whisper-cli/main binary in build/bin:" >&2; ls -l build/bin >&2; exit 1
fi
echo "BINARY=$BIN" | tee ../binary.txt
cp "$BIN" ../whisper-cli-staged
# Portable mode: backend shared libraries sit next to the binary; stage them too if present
ls build/bin/*.so build/bin/*.so.* 2>/dev/null | tee ../backend-libs.txt || true

# 3. Fetch the model ONCE on the hub
cd "$HOME/whisper-build"
if [ ! -f ggml-base.en.bin ]; then
  curl -L -o ggml-base.en.bin https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-base.en.bin
fi
BIN_SHA=$(sha256sum whisper-cli-staged | awk '{print $1}')
MODEL_SHA=$(sha256sum ggml-base.en.bin | awk '{print $1}')
echo "BINARY_SHA256=$BIN_SHA" | tee binary-sha256.txt
echo "MODEL_SHA256=$MODEL_SHA" | tee model-sha256.txt

# 4. Test clip: test.wav + expected.txt must have been placed in ~/whisper-build/
test -f test.wav
test -f expected.txt
ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1 test.wav | tee test-duration.txt || \
  python3 -c "import wave; w=wave.open('test.wav'); print('duration='+str(w.getnframes()/w.getframerate()))" | tee test-duration.txt

# 5. Stage the distribution: NFS shared mount (verified) + hub-local
VERSION_FILE=VERSION.txt
{
  echo "whisper.cpp commit: $COMMIT"
  echo "whisper.cpp version (git describe): $(cat version-describe.txt 2>/dev/null || echo unknown)"
  echo "clone route: $CLONE_ROUTE"
  echo "binary: $(basename "$BIN") (staged as whisper-cli)"
  echo "binary sha256: $BIN_SHA"
  echo "model: ggml-base.en.bin"
  echo "model sha256: $MODEL_SHA"
  echo "build flags: $BUILD_FLAGS"
  echo "built on: $(hostname) $(date -u +%Y-%m-%dT%H:%M:%SZ) EE 1445 task 35.13.8/15.13.20/12.11.14"
} > "$VERSION_FILE"
cat "$VERSION_FILE"

stage() {
  DEST=$1
  mkdir -p "$DEST"
  cp whisper-cli-staged "$DEST/whisper-cli"
  # portable backend libs, if the build produced them
  for so in whisper.cpp/build/bin/*.so whisper.cpp/build/bin/*.so.*; do
    [ -f "$so" ] && cp "$so" "$DEST/" || true
  done
  cp ggml-base.en.bin "$DEST/"
  cp test.wav expected.txt "$VERSION_FILE" "$DEST/"
  # transcribe.sh + install-node.sh are scp'd to ~/whisper-build/ before staging completes
  for s in transcribe.sh install-node.sh; do
    [ -f "$s" ] && cp "$s" "$DEST/" || echo "WARN: $s not present at staging time" >&2
  done
  chmod +x "$DEST/whisper-cli" || true
  ls -l "$DEST"
}
mount | grep ' /mnt/mirrorborn/shared ' | tee nfs-mount.txt || true
if mount | grep -q ' /mnt/mirrorborn/shared type nfs'; then
  echo "NFS_VERDICT=real shared nfs mount" | tee -a nfs-mount.txt
  stage /mnt/mirrorborn/shared/whisper-dist
else
  echo "NFS_VERDICT=NOT a shared nfs mount; hub-local only" | tee -a nfs-mount.txt
fi
stage "$HOME/whisper-dist"
echo "BUILD_DONE commit=$COMMIT bin_sha=$BIN_SHA model_sha=$MODEL_SHA flags=$BUILD_FLAGS"
