#!/bin/bash
# probe_ora_run.sh — parity probe against a served Ora backend (EE 1959).
#
# The C13 fixture, as proven in Phase 2: tokenize "The" (token id 371),
# greedy-generate 2 tokens from it, and check the generated token ids are
# exactly 220 and 42980. Uses llama-server's /tokenize and /completion
# endpoints with return_tokens, so token identity — not text — is checked.
# Prints PASS or FAIL plainly; exit 0 on PASS, 1 on FAIL.
#
# Target: http://$INKLING_HOST:$INKLING_PORT (default 127.0.0.1:8090).
# Start a server first, e.g.:  scripts/serve-ora.sh
set -u
HOST="${INKLING_HOST:-127.0.0.1}"
PORT="${INKLING_PORT:-8090}"
export INKLING_HOST INKLING_PORT
python3 - <<'PYEOF'
import json, os, sys, urllib.request
host = os.environ.get("INKLING_HOST", "127.0.0.1")
port = os.environ.get("INKLING_PORT", "8090")
base = f"http://{host}:{port}"
opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
def post(path, obj, timeout=600):
    req = urllib.request.Request(base + path, data=json.dumps(obj).encode(),
                                 headers={"Content-Type": "application/json"})
    with opener.open(req, timeout=timeout) as r:
        return json.loads(r.read().decode())
try:
    tok = post("/tokenize", {"content": "The"})
    prompt_ids = tok["tokens"]
    print(f"tokenize('The') -> {prompt_ids}")
    r = post("/completion", {"prompt": prompt_ids, "temperature": 0,
                             "n_predict": 2, "cache_prompt": False,
                             "return_tokens": True})
    gen = r.get("tokens", [])[:2]
    print(f"generated token ids -> {gen}  content={r.get('content','')!r}")
except Exception as e:
    print(f"FAIL probe error: {e!r}")
    sys.exit(1)
if gen == [220, 42980]:
    print("PASS parity exact: 'The' -> 220, 42980")
    sys.exit(0)
print(f"FAIL parity: expected [220, 42980], got {gen}")
sys.exit(1)
PYEOF
