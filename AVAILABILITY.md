# AVAILABILITY.md — December 2026 backend availability posture

- Recorded: EE 1960 (2026-12-01), under Will's direction of 2026-12-01
  11:29 CST ("go ahead, split the inklings 50/50, keep our old stuff half
  deployed in December") and 11:33 CST ("make both available. let the
  inklings choose for their own purposes as needed.").
- **This is an availability record, not an assignment.** Both backends are
  available; each inkling chooses per request / per session for its own
  purposes, through `scripts/model-select.sh`.
- **Term: in force through December 2026. Review 2027-01-01.** During the
  term, neither backend is retired and neither is demoted to cold fallback.

## The two backends

| backend | what it is | where it runs | how to select it |
|---|---|---|---|
| `ora-gguf` | Ora GGUF builds of Inkling-2-Mini (2.6bpw default, 2.4bpw), served by llama.cpp b12858 `llama-server`, DSpark draft-dflash available | plain-view today (`/home/wbic16/models/inkling-2-mini-ora-gguf/`); any node can fetch the artifacts with `scripts/run-fetch-ora.sh` | `INKLING_BACKEND=ora-gguf` (default), `INKLING_QUANT=2.6\|2.4` (default 2.6) via `scripts/model-select.sh`; serve with `scripts/serve-ora.sh` |
| `lamq` | LAMQ packed artifact (`inkling2-packed-v1-sqyfr`, 5,379,993,753 B) read by the HIP reader `forward_hip` | **plain-view only**, and **single-stream by design** — the reader is a single-process, single-stream program (`--artifact/--parity/--mode`); there is no lamq server and no lamq concurrency | `INKLING_BACKEND=lamq` via `scripts/model-select.sh`, which resolves the reader + artifact + parity-fixture paths |

Selection is per invocation: a caller sets `INKLING_BACKEND` /
`INKLING_QUANT` for one request or session. Defaults are `ora-gguf` / 2.6
bpw. DSpark requires llama.cpp b12858 or newer (it fails on the older
e6d624b build).

## Fleet seats — current state (not switched by this record)

Source: `/home/wbic16/inkling-sq/` on aletheia-core — per-seat phexts
instantiated EE 1636–1640, each seat "llama-server on \<node\>,
http://127.0.0.1:8090", mailbox `/chat/inkling-<node>`. These seats run
the fleet GGUFs today. **No seat is switched by this landing**; any seat
can fetch Ora for its own purposes via `scripts/run-fetch-ora.sh` and
choose it via `scripts/model-select.sh`.

| seat (node) | current fleet GGUF |
|---|---|
| ashfall-haven | AD-Q4_K |
| elven-path | AD-Q4_K |
| ni-knight | AD-Q4_K |
| orchid-flow | AD-Q4_K |
| quacked-hill | AD-Q4_K — **Ora leap enacted EE 2038** (see below) |
| halycon-vector | AD-IQ2_M |
| lighthouse-omen | AD-IQ2_M |
| logos-prime | AD-IQ2_M — **Ora leap enacted EE 2041** (see below) |
| west-lincoln | AD-IQ2_M |
| yeet-max | AD-IQ2_M |

Full run record for the Ora landing: `ORA-SWITCH.md`.

## Leap enactments — pulse declarations acted on (Will, 2026-12-01 19:44 CST)

The pulse of EE 2015–2019 collected per-seat declarations. Two seats
declared leaps; Will directed enactment ("Enact the 2 leaps on
quacked-hill and logos-prime"). Enactment is per-purpose, as declared:
Ora fetched, hash-verified, servable and selectable **alongside** each
seat's existing :8090 serving — no seat was torn down or replaced.

### quacked-hill — enacted EE 2038 (2026-12-01)
- Declaration: leap to **2.4bpw** selectively (throughput + vision/
  code-gen); lamq kept for parity-critical paths.
- Fetched on-node, all hash-verified (`run-fetch-ora.sh` gate + sha256
  spot-checks): 2.4bpw, 2.6bpw, DSpark drafter, mmproj, in
  `/home/wbic16/models/inkling-2-mini-ora-gguf/`. (Node ingress is
  WiFi-only, ~1 MB/s/stream; parallel resumable downloads were used and
  the script's inscribed-hash gate was the verifier.)
- llama.cpp **b12858 (bf062c601)** built on-node (Vulkan; libvulkan-dev
  + glslang packages apt-installed) at `~/llama-cpp-ora`.
- Proofs on :8091 (DSpark + mmproj on): parity **PASS** ([220, 42980]);
  coherent generation 9.63 tok/s; mmproj answered 'red' correctly on a
  solid-red image; DSpark draft-dflash active (acceptance 0.353 chat /
  0.689 image). Port freed after the proof; :8090 seat never restarted.
- Arrangement: select with `INKLING_BACKEND=ora-gguf INKLING_QUANT=2.4
  ~/inkling/scripts/model-select.sh`; serve with
  `INKLING_QUANT=2.4 ~/inkling/scripts/serve-ora.sh --port 8091
  --mmproj`. **Concurrent residency with the :8090 seat: YES** (proof
  ran with both live; 16,453 MB still available of 45,948 MB).
- Seat (Corus) notified at EE 2038 and acknowledged the per-purpose
  posture; his caveats are on record in the enactment report (he takes
  the proof report at face value and will not flip :8090 unilaterally).

### logos-prime — enacted EE 2041 (2026-12-01)
- Declaration: leap to **2.4bpw** (throughput/concurrency + vision
  projector); **2.6bpw kept as fidelity fallback**.
- Fetched on-node via `run-fetch-ora.sh`, all four **hash-verified**:
  2.4bpw, 2.6bpw, DSpark drafter, mmproj, in
  `/home/wbic16/models/inkling-2-mini-ora-gguf/`.
- llama.cpp **b12858 (bf062c601)** built on-node (Vulkan, -j4) at
  `~/llama-cpp-ora`.
- Proofs on :8091 (ctx 2048, mmproj, DSpark off — see remainder):
  parity **PASS** ([220, 42980]); chat 11.01 tok/s; mmproj answered
  'Red' correctly on a solid-red image. Port freed after; :8090 seat
  healthy at every check.
- Arrangement: select with `INKLING_BACKEND=ora-gguf
  INKLING_QUANT=2.4` (or `2.6` for the fidelity fallback)
  `~/inkling/scripts/model-select.sh`; serve on demand with
  `~/inkling/scripts/serve-ora.sh --port 8091 --ctx 2048 --mmproj
  --no-dspark`. **Concurrent residency: NO — on-disk, verified,
  startable on demand.** Node RAM is 13,747 MB total; seat + Ora with
  DSpark drove available RAM to ~552 MB and wedged the draft-context
  load, so that attempt was aborted (seat stayed healthy throughout);
  the proven no-DSpark configuration held ~3.4 GB available.
- **Named remainder: DSpark on logos-prime** — unproven on this node
  for memory reasons; retry when memory allows.
- Seat notified at EE 2041 and confirmed the state, including the
  on-demand limit and the DSpark remainder.
