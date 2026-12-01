# ORA-SWITCH.md — the Ora backend landing, Phases 1–3

- Recorded: EE 1960 (2026-12-01). Authorization: Will, 2026-12-01 11:29 CST
  ("go ahead, split the inklings 50/50, keep our old stuff half deployed in
  December") and 11:33 CST ("make both available. let the inklings choose
  for their own purposes as needed." / "track memory usage and concurrency
  too").
- Phase 1: Ora artifacts fetched + verified on plain-view; LAMQ liveness
  re-proven. Phase 2: Ora validation (parity, chat, DSpark, mmproj,
  speeds). Phase 3 (this record): the selection mechanism, scripts, and
  repo landing — plus GSM8K-32, memory, and concurrency measurements.
- Availability posture (December 2026, review 2027-01-01): `AVAILABILITY.md`.
  **No fleet seat was switched by this landing.**

## Artifacts (plain-view, EE 1960 sha256sum)

Directory: `/home/wbic16/models/inkling-2-mini-ora-gguf/`
Source: Hugging Face `oracomputing/Inkling-2-Mini-Ora-GGUF` @ revision
`bb3f8842fbaa865e000796de404d737b604b2728`, Apache-2.0 (Ora NOTICE retained
on redistribution; base model `thinkingmachines/Inkling-2-Mini`,
Apache-2.0 + Thinking Machines acceptable-use policy). Re-fetch any node
with `scripts/run-fetch-ora.sh` (pinned revision + inscribed hashes).

| artifact | size | sha256 |
|---|---|---|
| `Inkling-2-Mini-Ora-2.6bpw.gguf` | 8,449,059,776 B | `c301933ae1023faae1831c0fac38b0605a442d23cf98435de5505ab1b1e8bd3b` |
| `Inkling-2-Mini-Ora-2.4bpw.gguf` | 7,764,270,688 B | `f81ccaa973398ca861ddbd84b7cfe951730454f3dcdd7febd15b854f7cd35a51` |
| `dspark-Inkling-2-Mini-Q8_0.gguf` (arch `dflash`) | 404,128,384 B | `86d8b9cfa7a9b62e313b9063240b36b010926409c64f69c74c8d8840de52743f` |
| `mmproj-Inkling-2-Mini-BF16.gguf` | 641,805,856 B | `e86937671dcf6bd6bb512ed6c1cc0586fad5cdc0672786e2dd8b7dba619b06da` |

Both mains: arch `inkling2_loop`, 24 blocks, loop 6→18 count 3, context
1,048,576, 200,058-token tokenizer, identical baked chat template.
GGUF header censuses: `census/gguf-census-ora26.txt`,
`census/gguf-census-ora24.txt`, `census/gguf-census-dspark.txt`
(the census tool handles the `dflash` arch cleanly, EE 1960).

Runtime: llama.cpp **b12858** build on plain-view at
`~/llama-cpp-ora/build/bin/` (commit `bf062c601`). The older e6d624b build
also loads both mains, but **DSpark fails there — DSpark works only on
b12858+**, via `--spec-type draft-dflash`.

## Phase 2 validation results

- **Parity EXACT** vs the C13 fixture (greedy "The" → tokens 220, 42980)
  on both quants and both builds. The standing probe is
  `scripts/probe_ora_run.sh`.
- Chat, reasoning, and tool-use verified against the served backend.
- Speeds (loaded node): 2.6bpw **4.94 tok/s**, 2.4bpw **5.13 tok/s**;
  comparison point: HIP reader litmus **255.60 ms/token** unloaded.
- **DSpark on b12858**: code **7.50 tok/s**, 69.5% acceptance, **+56%**;
  prose **6.33 tok/s**, 58.1% acceptance, **+31%** (loaded node).
- **mmproj verified** with an image prompt on both builds.

## GSM8K-32 probe (EE 1951–1959, plain-view)

Genuine GSM8K test items, first 32 in file order (`problems.jsonl`
sha256 `a165394682d9e9d946feb77c64977476cac83bebad21d7a6d662a2e68e9604f0`),
llama.cpp b12858, `-c 8192`, temp 0, max_tokens 1024,
reasoning_effort "high", DSpark OFF, node load ~19–20.

- **Score 30/32 as run** — extraction: `####` from the content channel,
  falling back to the reasoning channel.
- **29/32 under strict content-only scoring** — idx 20's correct answer
  was recovered from the reasoning channel after a length truncation.
- Wrong: idx 21 (reasoning error). Parse failures: idx 16 (runaway
  reasoning, hit the token cap). Refusals 0, errors 0.
- Per-problem record on plain-view: `/home/wbic16/gsm8k-probe-ee1951/`.
- **Caveat:** LAMQ's 2.69bpw published figure is 148/200 on the **full**
  set. This probe is a 32-item slice, **not** a full-set estimate, and the
  two numbers are not directly comparable.

## Memory (EE 1957)

All measurements under GSM8K-probe contention, node load ~20–22. Method:
VmHWM peak RSS polled from `/proc`, read as root. **UMA caveat:** on the
Radeon 780M, device allocations sit outside process RSS, so the node
used-RAM delta on load is the capacity signal.

| backend | load VmHWM | gen VmHWM | node used-RAM delta on load |
|---|---|---|---|
| Ora 2.6bpw | 1.46 GiB | 1.47 GiB | +8,649 MB (`-c 2048`, 1 slot) |
| Ora 2.4bpw | 0.40 GiB | 0.41 GiB | +8,004 MB |
| LAMQ `forward_hip` | 0.85 GiB (single peak; load/gen not separable in the harness) | — | +4.99 GB device bytes via hipMalloc, per the reader's own record |

## Concurrency (EE 1957)

Same contention; temp 0, 64 tokens/stream, prompt "The capital of France
is", llama-server `-c 8192 --parallel N`. Aggregate / per-stream tok/s:

| backend | 1 slot | 2 slots | 4 slots |
|---|---|---|---|
| Ora 2.6bpw | 3.16 / 3.16 | 4.94 / 2.47 | 7.86 / 1.97 |
| Ora 2.4bpw | 5.63 / 5.63 | 8.36 / 4.18 | 12.44 / 3.11 |

Cross-quant deltas are contention-noisy; **the scaling shape is the
result**. LAMQ reader: **no concurrency** — single-process single-stream
by design (its args are exactly `--artifact/--parity/--mode gate|bench`,
verified in `src/forward_hip.cpp`). LAMQ single-stream bench medians:
255.60 ms/token (litmus, unloaded), 449.74 ms/token (EE 1951, contended),
506.38 ms/token (EE 1957, heaviest contention).

## LAMQ liveness (EE 1951)

- Artifact `/home/wbic16/lookatmyquant-scope/hf/inkling-5.4gb`:
  **63/63 SHA-256 OK** against the litmus download record; 5,379,993,753 B;
  format `inkling2-packed-v1-sqyfr`.
- Reader `/home/wbic16/lamq-reader/reader/build-hip/forward_hip`, parity
  fixture `/home/wbic16/lamq-parity`. **Gate ALL PASS**; 220 → 42980
  reproduced with all numerics identical to 2026-11-21.

## Bench legs — substitution note

`scripts/run-bench.sh` drives `bench/bench.py`, whose server binary is
hard-coded (`~/llama-bin/cpu/llama-server`) and whose legs are loop-count
variants of the fleet GGUFs; the Ora legs need the b12858 build and have
no loop-count axis, so a clean extension was not possible from the repo
alone. Instead, `scripts/run-bench-ora.sh` carries the Phase 2 + EE 1957
numbers as its header comment and provides runnable llama-bench-style
legs (plain + DSpark) through `model-select.sh`.

## Open item

- **Embeddings divergence (OPEN, not investigated here):** llama-server
  embeddings vs the LAMQ fixture `embed.npz` mismatch — correct 2304-dim
  shape, but per-token cosine 0.058–0.345, on both builds. Decode
  semantics are pinned by exact argmax parity; the suspected cause is a
  representation/stage difference in what llama.cpp exposes.

## Selection proofs (EE 1960, plain-view, through the mechanism)

Proofs run after the first landing commit, using the repo scripts copied
to plain-view; inscribed in the follow-up commit. See below.

Full logs on plain-view: `/home/wbic16/proof-ora.log`,
`/home/wbic16/proof-lamq.log`.

### Ora side — `INKLING_BACKEND=ora-gguf INKLING_QUANT=2.6`

Commands (repo scripts copied from this repo to plain-view
`~/inkling-phase3-scripts/`): `model-select.sh` (selection above),
`serve-ora.sh --port 8090` (DSpark on by default), `probe_ora_run.sh`,
one `/completion` generation, `serve-ora.sh --stop --port 8090`.

```
serve-ora: model=/home/wbic16/models/inkling-2-mini-ora-gguf/Inkling-2-Mini-Ora-2.6bpw.gguf quant=2.6 dspark=1 mmproj=0 port=8090 ctx=8192
SERVE_READY port=8090 model=/home/wbic16/models/inkling-2-mini-ora-gguf/Inkling-2-Mini-Ora-2.6bpw.gguf
tokenize('The') -> [371]
generated token ids -> [220, 42980]  content=' Ultimate'
PASS parity exact: 'The' -> 220, 42980
generation: ' Paris.\n\nThe capital of the United States is Washington, D.C.\n\nThe capital of the United Kingdom is'  (prompt "The capital of France is", 24 tokens)
PORT_FREE_CONFIRMED port=8090
ORA_PROOF_DONE
```

### LAMQ side — `INKLING_BACKEND=lamq`

Selection resolved reader `/home/wbic16/lamq-reader/reader/build-hip/forward_hip`,
artifact `/home/wbic16/lookatmyquant-scope/hf/inkling-5.4gb`, parity
`/home/wbic16/lamq-parity`. Proof used the reader's **gate mode** (the
stronger check: it re-verifies the parity fixture, not just a generation):

```
device: AMD Radeon 780M Graphics (HIP)
model loaded: 24 layers, embed V=201024, head V=200058
embed_prompt_0  relL2=1.544e-07  tol=1e-4  PASS  ("The cat sat on the mat.")
embed_prompt_1  relL2=1.812e-07  tol=1e-4  PASS  ("What is 2+2?")
embed_prompt_2  relL2=1.688e-07  tol=1e-4  PASS  ("Water is made of hydrogen and oxygen.")
step0 logits: max-abs=1.276e-04  tol=5e-3  PASS; top10 order MATCH; argmax=220 (expect 220) PASS
step1 logits: max-abs=7.892e-05  tol=5e-3  PASS; top10 order MATCH; argmax=42980 (expect 42980) PASS
forward gate: ALL PASS (0 failures)
LAMQ_PROOF_DONE
```

Both backend selections work through the new selection mechanism:
**ora-gguf/2.6 PASS, lamq gate ALL PASS (EE 1960).**
