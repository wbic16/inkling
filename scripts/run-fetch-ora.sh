#!/bin/bash
# run-fetch-ora.sh — pinned fetch of the Ora GGUF artifacts (EE 1959, 2026-12-01).
#
# Downloads the four Ora files from Hugging Face repo
# oracomputing/Inkling-2-Mini-Ora-GGUF pinned at revision
# bb3f8842fbaa865e000796de404d737b604b2728 into the canonical models dir
# and verifies each file's SHA-256 against the values inscribed below
# (measured on plain-view, EE 1959). Fails loud on any hash mismatch.
# Existing files that already verify are skipped (idempotent).
#
# Usage: run-fetch-ora.sh [dest-dir]     (default: $INKLING_MODELS_DIR or
#        /home/wbic16/models/inkling-2-mini-ora-gguf)
# HF access: uses $HF_TOKEN if set; the repo is public. On ranch nodes HF
# is reached via the ambient proxy exactly as the Phase 1 download was.
set -u
REV=bb3f8842fbaa865e000796de404d737b604b2728
REPO=oracomputing/Inkling-2-Mini-Ora-GGUF
DEST="${1:-${INKLING_MODELS_DIR:-/home/wbic16/models/inkling-2-mini-ora-gguf}}"
mkdir -p "$DEST" || exit 1

# filename sha256 size
FILES="
Inkling-2-Mini-Ora-2.6bpw.gguf c301933ae1023faae1831c0fac38b0605a442d23cf98435de5505ab1b1e8bd3b 8449059776
Inkling-2-Mini-Ora-2.4bpw.gguf f81ccaa973398ca861ddbd84b7cfe951730454f3dcdd7febd15b854f7cd35a51 7764270688
dspark-Inkling-2-Mini-Q8_0.gguf 86d8b9cfa7a9b62e313b9063240b36b010926409c64f69c74c8d8840de52743f 404128384
mmproj-Inkling-2-Mini-BF16.gguf e86937671dcf6bd6bb512ed6c1cc0586fad5cdc0672786e2dd8b7dba619b06da 641805856
"

fail=0
echo "$FILES" | while read -r name want size; do
  [ -n "$name" ] || continue
  path="$DEST/$name"
  if [ -f "$path" ]; then
    got=$(sha256sum "$path" | cut -d' ' -f1)
    if [ "$got" = "$want" ]; then echo "OK (already present, verified) $name"; continue; fi
    echo "present but hash mismatch, re-fetching: $name"
  fi
  url="https://huggingface.co/$REPO/resolve/$REV/$name"
  echo "fetch $url -> $path"
  if [ -n "${HF_TOKEN:-}" ]; then AUTH="--header=Authorization: Bearer $HF_TOKEN"; else AUTH=""; fi
  curl -fL $AUTH -o "$path.part" "$url" || { echo "FETCH FAILED: $name" >&2; exit 1; }
  mv "$path.part" "$path"
  got=$(sha256sum "$path" | cut -d' ' -f1)
  if [ "$got" != "$want" ]; then
    echo "SHA256 MISMATCH: $name got=$got want=$want" >&2
    exit 1
  fi
  actual=$(stat -c%s "$path")
  [ "$actual" = "$size" ] || { echo "SIZE MISMATCH: $name got=$actual want=$size" >&2; exit 1; }
  echo "OK (fetched, verified) $name"
done
rc=$?
[ $rc -eq 0 ] || { echo "run-fetch-ora: FAILED" >&2; exit $rc; }
echo "run-fetch-ora: all four artifacts verified in $DEST (HF $REPO @ $REV)"
