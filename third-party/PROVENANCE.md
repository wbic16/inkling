# Third-party provenance

Everything in this directory is someone else's work, kept because the run
depended on it byte-for-byte. It is **not** covered by this repo's LICENSE;
each item remains under its upstream terms.

## rse_looper — Eric E. / Tensorbend.ai

- Upstream: https://github.com/eelbaz/Recursive-Self-Improving-Loopers
- Commit: `765453d13878804c49876a656f39b57a4384dca4` (see `rse_looper/COMMIT.txt`)
- Contents: `rse_looper/` (the package as received: `fpsolve.py`,
  `looping.py`, `checkpoint.py`, `gspo.py`, `grader.py`, `pipeline.py`,
  `preflight.py`, `__init__.py`, `pyproject.toml`) and `rse-pkg.tgz`
  (the tarball exactly as received, sha256-verifiable against the unpacked
  copy).
- **Byte-unmodified.** `fpsolve.py` sha256
  `15510672e457b8dd215026cef50d3f0db6b82516e5d2f25704848e438635da26`.
  Our changes live outside this directory and are recorded in the repo's
  `PATCHES.md` (shims S1–S4, ports P1–P3, transport T1).

## llama.cpp-inkling2.py — the llama.cpp project

- The `inkling2` model definition from llama.cpp's gguf conversion
  tooling (imports `gguf`, `.base`), staged during the applicability recon
  for GGUF census/conversion reference. Kept for reference; the fleet
  runtime is llama.cpp itself, not this file.

## Inkling-2-Mini-Ora-GGUF — Ora Computing

- Upstream: Hugging Face `oracomputing/Inkling-2-Mini-Ora-GGUF`, pinned
  at revision `bb3f8842fbaa865e000796de404d737b604b2728`.
- License: Apache-2.0; the Ora NOTICE is retained on redistribution.
  Base model `thinkingmachines/Inkling-2-Mini` is Apache-2.0 plus the
  Thinking Machines acceptable-use policy.
- Contents (artifacts live on plain-view, not in this repo; hashes and
  sizes in `README.md` / `ORA-SWITCH.md`): two main GGUFs (2.6bpw,
  2.4bpw, arch `inkling2_loop`), the DSpark drafter
  (`dspark-Inkling-2-Mini-Q8_0.gguf`, arch `dflash`), and the vision
  projector (`mmproj-Inkling-2-Mini-BF16.gguf`). Fetch + verify with
  `scripts/run-fetch-ora.sh`.
- Tensor lineage is partly from Unsloth rev `8078d149…` per Ora's own
  README — that is Ora's claim, recorded as such, not independently
  verified here.
