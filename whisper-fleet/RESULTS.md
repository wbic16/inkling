# Whisper fleet rollout — RESULTS

Task 35.13.8/15.13.20/12.11.14 · Will (2026-11-29 00:32 CST): "OK, install whisper everywhere" +
"dispatch it via distributed jobs instead of overloading one node".
Executed EE 1445–1449 (2026-11-29 ~00:35–00:59 CST) by a coordinator fanning out per-node
install jobs in waves of ≤4 concurrent subagents.

## The standard install (identical on every node)

- **Engine:** whisper.cpp, commit `79b11911d9d38c4be2fc7dc8b4efeff3324c090f`
  (git describe `v1.9.6-181-g79b11911`), built ONCE on aletheia-core, CPU-only portable build:
  `cmake -DCMAKE_BUILD_TYPE=Release -DGGML_BACKEND_DL=ON -DGGML_CPU_ALL_VARIANTS=ON`
  (runtime CPU-variant libraries ship in the dist; `transcribe.sh` sets `LD_LIBRARY_PATH=$HOME/whisper`).
  No Python whisper stacks, no pip chains, no Nix anywhere.
- **Binary:** `whisper-cli` — sha256 `a6a1f83d7b10eb9fa1f2557ee10b1a8b13397fc51a5a676b9b6798fb9f41a4b3`
- **Model:** `ggml-base.en.bin` (147,964,211 B, fetched once on the hub from huggingface.co/ggerganov/whisper.cpp) —
  sha256 `a03779c86df3323075f5e796cb2ce5029f00ec8869eee3fdfb897afe36c6d002`
- **Distribution:** hub → fleet NFS `/mnt/mirrorborn/shared/whisper-dist/` (verified real shared mount:
  `orchid-flow.lan:/srv/mirrorborn/shared`, nfs4) + hub-local `~/whisper-dist/`. Nodes never pulled from the internet.
  One node (uncanny-valley, off-site) took the scp fallback.
- **Install location / uniform interface (every node):** `~/whisper/` containing `whisper-cli`,
  `ggml-base.en.bin`, the runtime `lib*.so*`, `transcribe.sh`, `test.wav`, `expected.txt`, `VERSION.txt`.
  Interface: `~/whisper/transcribe.sh <audio.wav> <out.json>` → timestamped segment JSON
  (whisper-cli `-l en -oj`). This is the exact interface the cw.wishnode pipeline will call.
- **Excluded by design:** little-mac (macOS; already runs the proven mlx-whisper stack) and
  awsbox (production contact surface, not a ranch node).

## Verification gate (per node)

Same test clip everywhere: `test.wav` — 11.600 s, 16 kHz mono, the opening of Crazy Wisdom #452
(no TTS exists on the hub; sliced from `cw452-session-01r3.mp4`, expected text from the episode transcript).
Expected text: "Welcome to the Crazy Wisdom Podcast. This podcast is for you if you have an insane
drive to find the truth of things. It's not the good answers that we seek, but the good questions."
test.wav sha256 `8cc7cfb13a0694a67907f24f5f32a0bcc8a40f15f1fb8db01ad911903796f1be`.
A node counts INSTALLED+VERIFIED only when its own `test-out.json` came back with that text
**and** both on-node sha256 readings match the standard above. Every verified node returned the
expected text **verbatim** (two segments: [00:00:00,000 → 00:00:04,960] + [00:00:04,960 → 00:00:11,440]).

## Per-node results

| Node | Status | Route | Wall (11.6 s clip) | Speed vs real time |
|---|---|---|---|---|
| aletheia-core (hub) | INSTALLED+VERIFIED | NFS (build node) | 1.58 s | ≈7.3× |
| ashfall-haven | INSTALLED+VERIFIED | NFS | 0.86 s | 13.5× |
| best-willow | INSTALLED+VERIFIED | NFS | 0.87 s | 13.3× |
| elven-path | INSTALLED+VERIFIED | NFS | 0.84 s | 13.8× |
| free-fall | INSTALLED+VERIFIED | NFS | 0.87 s | 13.3× |
| halycon-vector | INSTALLED+VERIFIED | NFS | 0.88 s | 13.2× |
| jacked-kite | INSTALLED+VERIFIED | NFS | 0.87 s | 13.3× |
| kaleidoscope-one | INSTALLED+VERIFIED | NFS | 0.84 s | 13.8× |
| lighthouse-omen | INSTALLED+VERIFIED | NFS | 0.87 s | 13.3× |
| logos-prime | INSTALLED+VERIFIED | NFS | 0.88 s | 13.2× |
| moon-beam | INSTALLED+VERIFIED | NFS | 0.86 s | 13.5× |
| ni-knight | INSTALLED+VERIFIED | NFS | 0.97 s | 12.0× |
| orchid-flow | INSTALLED+VERIFIED | NFS | 0.93 s | 12.5× |
| plain-view | INSTALLED+VERIFIED | NFS | 0.92 s | 12.6× |
| quacked-hill | INSTALLED+VERIFIED | NFS | 0.92 s | 12.6× |
| scroll-central | INSTALLED+VERIFIED | NFS | 0.93 s | 12.5× |
| uncanny-valley | INSTALLED+VERIFIED | scp fallback (hub→VM→node; no NFS off-site, hub key not granted there) | 0.85 s | 13.6× |
| west-lincoln | INSTALLED+VERIFIED | NFS | 0.93 s | 12.5× |
| yeet-max | INSTALLED+VERIFIED | NFS | 0.92 s | 12.6× |
| aurora-continuum | PENDING-UNREACHABLE | — | — | — |
| chief-of-staff | PENDING-UNREACHABLE | — | — | — |
| chrysalis-hub | PENDING-UNREACHABLE | — | — | — |
| delta-wood | PENDING-UNREACHABLE | — | — | — |
| great-white | PENDING-UNREACHABLE | — | — | — |
| rock-mountain | PENDING-UNREACHABLE | — | — | — |
| victory-galleon | PENDING-UNREACHABLE | — | — | — |

**Totals: 19 INSTALLED+VERIFIED · 0 INSTALLED-UNVERIFIED · 7 PENDING (of 26).**
Fleet speed on the test clip: 12.0–13.8× real time on the satellite nodes; the hub ran 7.3×
(it was simultaneously building/serving the rollout).

## PENDING evidence (one genuine attempt each — name route + one tailnet-IP route, no loops)

All seven were already tailnet-offline at the EE 1321–1322 fleet census; this rollout re-confirmed
each with fresh probes at EE 1447–1449:

- **rock-mountain** (100.69.163.95) — `nc: proxy read: Broken pipe` on both attempts; identical
  signature to the census. Sabbatical wake was due 2026-11-29; checked 00:47 CST — not yet awake.
- **delta-wood** (100.89.93.55) — name route `Connection timed out`; IP route broken pipe. No SSH handshake reached.
- **great-white** (100.124.146.124) — TCP timeout on name, IP, **and** via-hub routes (~22–27 s each);
  never reached auth, so the historical "key grant missing" note is neither confirmed nor ruled out.
- **aurora-continuum** (100.72.166.84) — name timeout; IP broken pipe. Offline 9d at census.
- **chief-of-staff** (100.81.35.109) — port-22 timeouts on both routes. Fleet record: an agent peer
  who holds no fleet machine slot; the census-listed peer IP does not answer.
- **chrysalis-hub** (100.119.89.64) — port-22 timeouts on both routes. Last seen 278d before the census.
- **victory-galleon** (100.88.12.86) — port-22 timeouts on both routes. Last seen 230d before the census — longest-dark node.

When any of these returns to the tailnet, the install is one command on the node:
`sh /mnt/mirrorborn/shared/whisper-dist/install-node.sh /mnt/mirrorborn/shared/whisper-dist`
(then read back `~/whisper/test-out.json` against the gate above).

## Notes from the run

- **Host-key repairs:** this VM's known_hosts had been wiped by a VM replacement; several nodes
  (ni-knight, scroll-central, orchid-flow, quacked-hill, plain-view, uncanny-valley) first answered
  `Host key verification failed` and were repaired with the documented one-shot
  `StrictHostKeyChecking=accept-new` connection (TOOLS.md), after which strict fleet-ssh passed.
  That was a local VM fault, never a node fault.
- **free-fall** had an earlier broken-pipe report (parent brief); it answered on the first attempt
  here and verified cleanly — no recurrence.
- **uncanny-valley** is off-site (Jared's): no ranch NFS mount and the hub's SSH key is not granted
  there, so its dist travelled hub → this VM → node by direct tailnet scp. Interface and hashes identical.
- Tooling of record: `build-whisper.sh` (hub build), `install-node.sh` (per-node install + timed
  verification), `transcribe.sh` (the uniform wrapper) — in this directory and in wbic16/inkling.
