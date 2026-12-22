# ABRASAX RUNBOOK â€” deploy & run (whole system)

_Version: 2026-10-31 Â· Compiled from wave-1 subagent reports (`LOGS\subagents\agent_*.md`),
live process/port sweeps on this host (BASEDGOD, Windows 10, GTX 1660 Ti 6 GB, CUDA 13.4),
and `ORCHESTRA_LOG.md` / `ABRASAX_ALIGNMENT.md` / `FINDINGS_*.md`.
Only states that were actually observed or executed are marked "verified"._

Operational invariant (from `DOC\ABRASAX_ALIGNMENT.md`): **exactly one live process per role**.
One port, one owner. Never start a second `host.py`; kill children before hosts.

---

## 1. Interpreters on this host

| Interpreter | Path | Used for |
|---|---|---|
| Python 3.11 (system) | `C:\Users\lucar\AppData\Local\Programs\Python\Python311\python.exe` | most live services (host/orchestrator/jev_server/brain/writer/overlay) â€” verified running |
| `C:\abrasax\.venv` | `C:\abrasax\.venv\Scripts\python.exe` | `neo_chat.py` (has numpy 2.4.6; hermes venv does not) â€” verified |
| Hermes venv python | `C:\Users\lucar\AppData\Local\hermes\installs\963bca82cc65020c\environments\5c935fe120f64309965c21d03cf4ab9b\venv\Scripts\python.exe` | `abrasax_one_stack.cmd` default; wave-1 science stack runs (numpy 2.5.4 installed) |
| Node | `C:\Program Files\nodejs\node.exe` | GGUFF, TS relay, term.mjs |
| LMS CLI | `C:\Users\lucar\.lmstudio\bin\lms.exe` | LM Studio model load/unload (used by model_pinner) |

git-bash note: prefix native kills/builds with `MSYS_NO_PATHCONV=1` (e.g. `MSYS_NO_PATHCONV=1 taskkill /PID <pid> /T /F`).

---

## 2. Starting every service (ordered)

### Phase 0 â€” LM Studio (external app)

- Start the LM Studio desktop app; it binds `0.0.0.0:1234`. Guardrail settings already
  raised to 8 GB + `alwaysAllowLoadAnyway` in LM Studio's settings.json (pre-existing fix).
- The pinned model is `deepseek/deepseek-r1-0528-qwen3-8b` (Q3_K_L 4.4 GB, ctx 4096, gpu 0.75).
  Do not load any other model â€” `model_pinner` will unload it.
- Verify: `curl http://127.0.0.1:1234/api/v1/models`

### Phase 1 â€” C:\abrasax core (host â†’ orchestrator + jev_server)

Preferred launcher (runs pre-flight audit, starts guarded host, post-flight audit):

```bat
C:\abrasax\SCRIPTS\launchers\abrasax_one_stack.cmd
```

Manual equivalent (host is singleton-guarded; safe to re-run â€” duplicate is refused):

```bat
cd /d C:\abrasax
python host.py
```

Detached launch pattern used by wave-1 (logs â†’ `LOGS\subagents\host_launch.log`):

```powershell
powershell -NoProfile -Command 'Start-Process -PassThru -FilePath "<python.exe>" -ArgumentList "C:\abrasax\host.py" -WorkingDirectory "C:\abrasax" -WindowStyle Hidden -RedirectStandardOutput "C:\abrasax\LOGS\subagents\host_launch.log" -RedirectStandardError "C:\abrasax\LOGS\subagents\host_launch.err.log"'
```

- `host.py` spawns `orchestrator.py` (change-driven build loop, JEV-gated) and
  `tools\jev_server.py` **only if port 7798 is free**. Logs: `logs\host.log`, `LOGS\orchestra.log`.
- Orchestrator refuses to patch `host.py`/`orchestrator.py` themselves; patches land as
  `<file>.pre-orchestra` backups first.

### Phase 2 â€” brain services (C:\abrasax)

```bat
cd /d C:\abrasax
C:\Users\lucar\AppData\Local\Programs\Python\Python311\python.exe -m abrasax.brain serve --port 9626
C:\Users\lucar\AppData\Local\Programs\Python\Python311\python.exe C:\abrasax\tools\brain_state_writer.py
```

- brain CLI: `-m abrasax.brain status|step|selftest|serve|fly`.
- **Known defect:** `/state` and `/activity` return HTTP 500 until the missing
  implementation is restored (see Â§6.3). The listener still binds 9626.
- Optional second feed server: `python C:\abrasax\tools\jev_server_fused.py` â†’ :7801
  (serves the whole `C:\abrasax` tree). Pick ONE jev server; 7798 is canonical.

### Phase 3 â€” C:\vlc-build watchdog chain

```bat
cd /d C:\vlc-build
python watchdog.py
```

`watchdog.py` is a singleton that spawns and keeps alive, verified from its source:

- `dolphin_master.py` (keeper / VLC-build brain, deepseek-only, safe mode OFF)
- `scan_head.py` (PC delta scan) and `watch_head.py` (vision stream every 90 s)
- TS relay from `C:\Users\lucar\OneDrive\Desktop\LOCAL AI`:
  `node --import ./node_modules/tsx/dist/loader.mjs src/server.ts` â†’ :7799
- VLC with rc interface:
  `"C:\Program Files\VideoLAN\VLC\vlc.exe" --avcodec-threads=3 --ffmpeg-threads=3 --avcodec-hw=any --no-plugins-cache --loop --intf qt --extraintf rc --rc-host=127.0.0.1:9999 "F:\SORTED_MEDIA\Videos\05_Huge_Over_5GB"`

Manual VLC rc restart (no playlist): `vlc --extraintf rc --rc-host 127.0.0.1:9999`

### Phase 4 â€” model_pinner (deepseek-only residency enforcement)

```bat
cd /d C:\vlc-build
python model_pinner.py
```

Every 60 s: unloads any resident model that is not `deepseek/deepseek-r1-0528-qwen3-8b`
and reloads the pinned one. Log: `C:\vlc-build\logs\model_pinner.log`.

### Phase 5 â€” GGUFF self-optimization loop

```bat
cd /d C:\abrasax\GGUFF
run.cmd
rem or directly:  node gguff.mjs --pace 8000  (options: --rounds N --model M --goal "...")
```

- Default model: `deepseek/deepseek-r1-0528-qwen3-8b`; base URL `http://127.0.0.1:1234/v1`.
- `run.cmd` overrides: `ABRASAX_ROOT=F:\abrasax-backup\ABRASAX`,
  `GGUFF_MODEL=neo` â€” **conflicts with the
  deepseek-only directive**; prefer the direct `node gguff.mjs` invocation.
- State: `ledger.jsonl`, `state.json`; log: `run.log`.
- Stop: `python C:\abrasax\tools\stop_gguff.py`

### Phase 6 - gateway layer (C:\abrasax\GATEWAY)

Two gateways are live and they are different things:

**A. Neotron gateway :2645** is DEPLOYED (`GATEWAY\neotron_gateway.py`, stdlib
only, no FastAPI). Verified 2026-11-01 04:00 EDT:

```bat
python C:\abrasax\GATEWAY\neotron_gateway.py
```

- `GET /health` -> 200, `providers_healthy: 3/3` (2 NVIDIA NIM key slots +
  DeepSeek), `routes` map, `model` = the NVIDIA default.
- `GET /v1/models` -> 87 models, NVIDIA NIM merged with DeepSeek.
- `POST /v1/chat/completions` routes by model name, decided before the call:
  | model | upstream | notes |
  |---|---|---|
  | `deepseek-flash`, `deepseek-*`, `deepseek/*` | api.deepseek.com | id verbatim |
  | `auto`, `default`, `neotron*`, empty | NVIDIA DEFAULT_MODEL | flagged |
  | `vendor/name` | NVIDIA NIM | id verbatim |
  | anything else (GGUF path, bare name) | NVIDIA DEFAULT_MODEL | **flagged** |
- Every response carries `X-Neotron-Model` (what served), `X-Neotron-Model-Requested`,
  and `X-Neotron-Model-Substituted: 1` when they differ. A substitution is never silent.
- An upstream model rejection answers **404 `model not found upstream`** with
  `upstream_status` and the upstream body -- not a 502 that reads like an outage.
- Streaming (SSE) verified for both upstreams: `tools\verify_gateway_stream.py` -> 0 failed.
- Client auth: `NEOTRON_GATEWAY_API_KEY` (comma-separated list). NVIDIA keys are
  never accepted as client auth and never logged.

**B. abrasax gateway :9001** (`python -m abrasax gateway --port 9001`) -> `/v1/models`
answers 200 with 10 local models; serves `deepseek-flash` when asked.

Other files in `GATEWAY\`: `lmstudio_bridge.py`, `local_agent.py`, `lmsdk-ts\`, `wasm\`.

### Phase 7 â€” UI dashboard

```bat
cd /d C:\abrasax
python -m http.server 8090 --bind 127.0.0.1 --directory UI\abrasax-ui\web
```

Vanilla HTML/JS, no build step. Entry: `landing.html`; surfaces: console, unified, index
(gateway chat), sensors, world. Verified live on :8090.

### Related one-shots / secondary daemons

| Service | Command | Port | Notes |
|---|---|---|---|
| Floating brain overlay | `python C:\abrasax\ENGINE\floating_brain\imgui_overlay.py --width 760 --height 760 --topmost` | 9627 | verified running |
| fb_server (floating-brain CUDA) | `C:\abrasax\ENGINE\floating_brain\cuda\bin\fb_server.exe` | 9700 | live instance currently runs from `F:\abrasax-backup\...\fb_server.exe` |
| build loop | `python -m abrasax buildloop` | â€” | |
| Drive re-index | `python C:\abrasax\SCRIPTS\reindex_drive_inventory.py` | â€” | one-shot, not a daemon |
| Pulse loop | `C:\abrasax\scripts\pulse_start.cmd` / `pulse_stop.cmd` | â€” | **broken on this host**: hardcodes a `C:\Users\sirch\...` python that does not exist |
| Alignment enforcement | `python C:\abrasax\SCRIPTS\automation\abrasax_watchdog_align.py --interval 45` | â€” | verified running (writes `LOGS\align_watchdog.jsonl`) |

---

## 3. Expected ports

| Port | Service | Script / owner | Expected | Observed 2026-10-31 ~20:05 EDT |
|---|---|---|---|---|
| 1234 | LM Studio API | app (0.0.0.0) | UP | **UP** (PID 10632) |
| 2645 | Neotron gateway (NVIDIA NIM + DeepSeek) | `GATEWAY\neotron_gateway.py` | UP | **UP -- 3/3 providers, 87 models, SSE on both upstreams** |
| 5000 | UI chat backend | `UI\abrasax-ui\web\serve_chat.py` (Flask+httpx) | optional | DOWN (never started; deps unverified) |
| 7798 | JEV brain feed server | `tools\jev_server.py` (spawned by host.py) | UP | **UP** (PID 23004) |
| 7799 | TS relay | `LOCAL AI\src\server.ts` (spawned by watchdog) | UP | **DOWN** at final audit (watchdog chain absent) |
| 7801 | jev_server_fused (variant) | `tools\jev_server_fused.py` | standalone | **UP** (PID 18240) â€” redundant vs 7798 |
| 8090 | UI dashboard | `python -m http.server 8090 ... UI\abrasax-ui\web` | UP | **UP** (PID 17396) |
| 8791 | ABXU bridge | (removed in consolidation) | expected by UI-STACK.md | **GONE** â€” no server implements it |
| 9001 | web chat gateway | â€” | expected by index.html | not listening |
| 9623/9624/9625 | ws-hub / legacy brains | cellbrain/synaptic | optional | DOWN (killed 10-31, optional) |
| 9626 | synaptic brain API | `python -m abrasax.brain serve --port 9626` | UP | **listening but /state /activity return 500** (missing TOOLS impl, Â§6.3) |
| 9627 | floating brain overlay | `ENGINE\floating_brain\imgui_overlay.py` | UP | **UP** (PID 9240) |
| 9700 | fb_server (floating brain CUDA) | `fb_server.exe` | UP | **UP** (PID 7680, F: backup copy) |
| 9999 | VLC remote (rc) | watchdog VLC launch | UP | **DOWN** (VLC running without rc) |

Health sweep (git-bash): `curl -s -m 3 -o /dev/null -w "%{http_code} " http://127.0.0.1:<port>/<path>`

---

### llama.cpp on :8083 -- completions AND embeddings

The 10,752-byte `BUILD\llamacpp\build\bin\llama-server.exe` is an **apphost**,
not a stub: it loads `llama-server-impl.dll` (present, 6.8 MB) and runs
(`--version` -> `version: 0.7.0-dev`). Verified 2026-11-01:

```bat
set ABRASAX_EMBED_MODEL=lfm
set ABRASAX_EMBED_URL=http://127.0.0.1:8083/v1/embeddings
BUILD\llamacpp\build\bin\llama-server.exe ^
  --model "%USERPROFILE%\.lmstudio\models\lmstudio-community\LFM2.5-1.2B-Instruct-GGUF\LFM2.5-1.2B-Instruct-Q6_K.gguf" ^
  --port 8083 --host 127.0.0.1 -ngl 99 -c 4096 --embeddings --pooling mean
```

- `/v1/chat/completions` -> 200, real completion.
- `/v1/embeddings` -> 200, **dim 2048**.
- Without `--embeddings`: 501 "does not support embeddings".
- With `--embeddings` but default pooling: 400 "Pooling type 'none' is not OAI
  compatible". `--pooling mean` is required.

`tools\brain_state_writer.py` now honours `ABRASAX_EMBED_URL` /
`ABRASAX_EMBED_MODEL` and loads `.env`. Before that it posted to LM Studio
:1234 only -- which is not running -- and wrote `embed_ok: false, dist: 1.4168`
every cycle. With :8083 it writes `embed_ok: true, embed_dim: 2048,
embed_mode: lfm-2048, dist: 13.5393` (deterministic across runs).


## 4. Rollback & recovery

### Kill-stack scripts (all verified present in `C:\abrasax\SCRIPTS`)

```bat
REM audit only â€” never mutates
python C:\abrasax\SCRIPTS\automation\abrasax_align.py

REM kill duplicate stacks (keeps oldest; kills children BEFORE hosts)
python C:\abrasax\SCRIPTS\automation\abrasax_reconcile.py

REM continuous enforcement, every 45 s -> LOGS\align_watchdog.jsonl
start "" /min python C:\abrasax\SCRIPTS\automation\abrasax_watchdog_align.py --interval 45

REM bring up exactly one stack (guard refuses duplicates)
C:\abrasax\SCRIPTS\launchers\abrasax_one_stack.cmd
```

### Manual kills (wave-1 verified patterns)

- Whole tree kill: `MSYS_NO_PATHCONV=1 taskkill /PID <pid> /T /F` (venv launcher +
  real interpreter are two processes â€” always `/T`).
- Stop GGUFF: `python C:\abrasax\tools\stop_gguff.py` (matches `gguff.mjs` /
  `GGUFF\run.cmd` by command line, never by path).
- Stop pulse: `C:\abrasax\scripts\pulse_stop.cmd`.
- Watchdog kills duplicate watchdogs itself at startup (`taskkill /F /PID` sweep).
- Singleton locks: `C:\abrasax\LOGS\locks\<role>.lock` (JSON: pid, role, started, cmdline).
  A lock held by a live pid refuses new claims; a dead-pid lock is reclaimed
  automatically. Do not hand-edit `abrasax_singleton.py`'s `_pid_alive` (argtypes matter).

### Order of operations (hard rules from ABRASAX_ALIGNMENT.md)

1. Kill children before hosts (a killed host respawns children via a live parent).
2. Never start a second `host.py` / second drive crawler / second handle to
   `orchestra.log` / `host.log`.
3. `reindex` count 0 is normal (one-shot job).

### Backup locations (verified on disk)

| What | Where |
|---|---|
| Full backup tree (source of several live processes) | `F:\abrasax-backup\ABRASAX` |
| Env snapshots | `C:\abrasax\.env.bak-localmodel`, `C:\abrasax\.env.pre-deepseek-fix.bak` |
| Pre-alignment rollback originals | `C:\abrasax\host.py.pre-align.bak`, `orchestrator.py.pre-align.bak`, `SCRIPTS\automation\abrasax_singleton.py.broken.bak`, `SCRIPTS\automation\abrasax_align.py.pre-fast.bak` |
| Orchestrator patch backups | `<patched-file>.pre-orchestra` (next to each patched file) |
| JEV-guard removal backups | `<file>.bak-jevfix` (wave-1 fix_jev_patch) |
| Brain UI backup | `C:\abrasax\brain.html.bak-osiris` |
| Brain module backups | `C:\abrasax\abrasax\brain.py.bak-*`, `tools\brain_state.py.bak-*`, `tools\brain_state_writer.py.bak-*` |
| GGUFF script backups | `C:\abrasax\GGUFF\gguff.mjs.bak-20261031-*` |
| Vault | `C:\abrasax\_VAULT\` (contents not inspected) |

### Recovery of a crashed stack

1. `abrasax_one_stack.cmd` (restores host+orchestrator+jev_server; idempotent).
2. `python C:\vlc-build\watchdog.py` (restores keeper/heads/relay/VLC).
3. `python C:\vlc-build\model_pinner.py` (restores residency enforcement).
4. Restart brain (`-m abrasax.brain serve --port 9626`) and UI
   (`python -m http.server 8090 --bind 127.0.0.1 --directory UI\abrasax-ui\web`).
5. Verify with the port table above; expect a possible second crash shortly after a
   hard reboot (historical pattern).

---

## 5. Credential locations (paths only â€” never values)

| Credential | File |
|---|---|
| JEV_API_KEY, NVIDIA_API_KEY_1, XPL_API_KEY, DEEPSEEK_API_KEY, LOCAL_MODEL | `C:\abrasax\.env` |
| NVIDIA_API_KEY_2, GITHUB_PAT | `C:\vlc-build\.env` (wins over `C:\abrasax\.env` in orchestrator `load_env`) |
| DeepSeek fallback key | `C:\abrasax\orchestrator.py` â†’ `ENV_FALLBACKS` (in source, not env) |
| LM Studio config / guardrails | `C:\Users\lucar\.lmstudio\` (settings.json, models) |
| Hermes app env | `C:\Users\lucar\AppData\Local\hermes\.env` (propagates to child processes) |
| Vault dir | `C:\abrasax\_VAULT\` |
| Key probe metadata | `C:\abrasax\_keys_probe.json` |

Treat `C:\abrasax\logs\`, `C:\abrasax\LOGS\`, `C:\vlc-build\logs\` as sensitive (may
contain request bodies). Wave-3 security sweep (credential leaks in logs) is pending.

---

## 6. Known limitations (wave-1 verified only)

1. **XPL has no credits.** `POST https://api.experientiallabs.ai/v1/chat/completions`
   â†’ 429 `insufficient_credits` (probed 2026-10-31 19:32). Orchestrator now catches
   HTTPError and auto-demotes the endpoint (FIX-4) instead of burning 20 s cycles.
2. **Deepseek-only residency is directive, not currently enforced.**
   `model_pinner.py` unloads every non-`deepseek/deepseek-r1-0528-qwen3-8b` model every
   60 s â€” but it is **not running** right now, and GGUFF's `run.cmd` pins a foreign
   model (`neo`). qwen3-vl / gemma / lfm / nomic
   GGUF files exist locally and must stay non-resident. Also: the local GGUF id
   `deepseek-r1-0528-qwen3-8b` is **not** a valid API model name on the DeepSeek
   platform (platform serves deepseek-flash / deepseek-v4-pro).
3. **brain TOOLS dir is missing.** `C:\abrasax\TOOLS\source-tools\brains\abraxas_synaptic_brain.py`
   (the SynapticField implementation the facade imports) does not exist on this host â€”
   verified live: `GET /state` and `/activity` on :9626 return
   `{"error": "FileNotFoundError: brain implementation missing: ..."}`. The facade has
   no fallback. Restore the `TOOLS\source-tools\brains\` subtree from a backup to fix.
   `brain.py` also points `FLY_DIR` at `C:/Users/sirch/flybrain-research` (absent here).
4. **vlc-build watchdog chain was down at final audit** (was up at 19:30 per pcscan):
   TS relay :7799 closed, VLC running without rc (:9999 dead), keeper/heads absent.
   `node term.mjs` runs 3Ã— concurrently â€” likely duplicates.
5. **UI bridge :8791 is gone** â€” `UI-STACK.md` and `console.js` expect
   `/api/static`, `/api/brain`, `/api/stress`, `/api/models` on :8791 but no server
   implements them; console degrades by design. Web chat gateway :9001 not listening;
   `serve_chat.py` :5000 not started (needs Flask+httpx in an unidentified venv).
6. **fb_server :9700 runs from the F: backup tree**, not the `C:\abrasax` copy.
7. **Guru GGUFF rounds currently fail**: rounds 81â€“87 show
   `HTTP 400 "Model is unloaded."` and reload attempts dying with
   `Engine protocol startup was aborted` â€” the model-churn failure mode, not a
   code crash; self-heal keeps retrying.
8. **Two jev servers coexist** (7798 canonical via host.py, 7801 fused variant).
   Pick one (pcscan recommendation: keep 7798).
9. **`pulse_start.cmd` is dead on this host** (hardcoded `C:\Users\sirch\...` python).
10. **neo_chat.py requires `C:\abrasax\.venv`** (numpy 2.4.6); hermes venv lacks numpy.

---

## 7. Verified-good (wave-1 regression baseline)

- Core stack: `host.py` / `orchestrator.py` / `agents.py` / `neo_chat.py` parse;
  4 orchestrator bugs fixed; `neo_chat.py --selftest` 6/6 under `C:\abrasax\.venv`.
- Science stack 9/9: physics, quantum, math7d, qaoa, k7d (13/13), bio_cipher, fusion
  chain 7/7 (deterministic seed), CUDA kernel_selftest 12/0, bio_selftest 5/0.
- CUDA kernels rebuilt in place (sm_75, 13+3 kernels, cubins valid ELF).
- CORE metrics registry: 36/36 tests (stdlib-only package).
- External APIs: JEV 200, NVIDIA Ã—2 200, DeepSeek 200 (fallback key), GitHub 200,
  XPL 429 (no credits).
- brain UI on :7798 renders state + verdicts (node DOM-stub smoke test PASS).

