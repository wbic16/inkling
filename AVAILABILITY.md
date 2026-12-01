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
| quacked-hill | AD-Q4_K |
| halycon-vector | AD-IQ2_M |
| lighthouse-omen | AD-IQ2_M |
| logos-prime | AD-IQ2_M |
| west-lincoln | AD-IQ2_M |
| yeet-max | AD-IQ2_M |

Full run record for the Ora landing: `ORA-SWITCH.md`.
