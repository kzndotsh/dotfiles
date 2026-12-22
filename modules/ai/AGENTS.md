# AGENTS.md — ai

> Scope: `modules/ai` — inherits [`AGENTS.md`](../../AGENTS.md) unless noted.

Desktop AI inference, voice, and kiro-gateway. RX 6700 XT (12 GB VRAM, gfx1031; ROCm runs it as gfx1030) + 128 GB RAM.

**Rule:** Only one heavy GPU consumer at a time — Ollama or ComfyUI.

## Files

| File | Port(s) | Always on? | Role |
|------|---------|-----------|------|
| `default.nix` | — | — | Dispatcher; Docker backend |
| `ollama.nix` | `:11434` | yes | Ollama ROCm + custom models (no 30B/35B disk cache) |
| `comfyui.nix` | `:8188` | no | Image gen (Docker) — on-demand |
| `open-webui.nix` | `:4000` | yes | Chat UI + ComfyUI image gen + open-terminal (`127.0.0.1:8000` only) |
| `voice.nix` | catalog | no | STT/TTS; flags in `hosts/desktop/configuration.nix` |
| `w-okada.nix` | `:18888` | no | w-okada RVC (ROCm venv + virtual mic) |
| `kiro-gateway.nix` | `:9000` | yes | Anthropic-compatible proxy |
| `kirocrew.nix` | `:5476` | login | Kiro Crew gateway (user unit, or system unit with `mullvad.enable`; drives `kiro-cli`) |
| `kirocrew-mullvad.nix` | — | with crew | Netns `crew` + Mullvad WireGuard + host forwarders (`ai.kirocrew.mullvad`) |
| `llmcord.nix` | — | yes | Discord bot (llmcord) → kiro-gateway `:9000`; `ai.llmcord.*`; `llmcord` group in `secrets/desktop.yaml` |
| `opencode.nix` | — | — | Declarative `~/.config/opencode/opencode.jsonc` (tmpfiles symlink) |
| `risuai.nix` | `:6001` | no | RisuAI character-chat UI (Docker) — on-demand; loopback only |
| `airi.nix` | `:6100` | no | AIRI Stage Web companion (Docker) — on-demand |

## Usage

```bash
systemctl start docker-comfyui        # :8188 — unload Ollama first (`ollama ps`)
systemctl start comfyui-models        # idempotent model downloads
systemctl start docker-speaches       # STT :8300
systemctl start docker-kokoro-tts     # TTS :8880
systemctl start fish-audio-suite-proxy # TTS :8849 (FISH_API_KEY; native service from the fish-audio-suite flake)
ollama run hauhau-qwen35
ollama ps
systemctl start docker-risuai          # :6001 — character chat UI (Ollama in UI settings)
systemctl start docker-airi            # :6100 — AIRI companion UI (providers in browser)
```

## Verify

```bash
nix build .#nixosConfigurations.ikigai.config.system.build.toplevel
```

## ROCm / gfx1030 (RX 6700 XT)

- Spoof gfx1031 as gfx1030: `HSA_OVERRIDE_GFX_VERSION=10.3.0` (Ollama + ComfyUI)
- **Ollama:** works with flash attention + q8_0 KV cache
- **ComfyUI:** Docker only — image `qinzhen/comfyui-rocm72:local` (ROCm 7.2 matched stack). Native pip/venv wheels are broken on gfx1030 (MIOpen / hipBLASLt). See `comfyui.nix` for env vars.
- **Do not** use `--enable-dynamic-vram` on gfx1030 (GPU coredump)
- **Do not** force COMPUTE power profile from udev (fights 3D games)
- Kernel: `amdgpu.lockup_timeout=5000,...`, `gpu_recovery=1` in `boot/kernel.nix`
- GameMode unloads Ollama before CS2 (`gamemoderun %command%`)

### ComfyUI (active config)

- Unit: **`docker-comfyui`**, not `comfyui`
- Launch args: `--listen 0.0.0.0 --port 8188 --fp16-vae --lowvram --reserve-vram 2.5`
- **Do not add:** `--enable-dynamic-vram`, `--disable-smart-memory`, `--reserve-vram 3`, `HIP_LAUNCH_BLOCKING=1`
- Image must exist locally; `comfyui-models` gets `HF_TOKEN` + `CIVITAI_TOKEN` from `secrets/desktop.yaml`
- First Docker start may create `/opt/comfyui` as root — `chown` once if `comfyui-models` cannot write

### VRAM (12 GB, 2.5 GB reserved)

SDXL alone works with Ollama unloaded. SDXL + large LLM or FLUX schnell alone will OOM.

## Ollama gotchas

- **Do not** set `services.ollama.syncModels = true` — deletes custom aliases
- Context pinned 8k; `NUM_PARALLEL=1`, `MAX_LOADED_MODELS=1`, `KEEP_ALIVE=10m` — check `ollama ps` for spill to CPU
- `HSA_NO_SCRATCH_RECLAIM=1` holds scratch until service exit (VRAM tax)
- GameMode `keep_alive=0` unloads resident models
- One tag per recipe in `ollama ls`. GPU-fit only: 4–12B. DeepSeek-R1 14B (stock + abliterated) removed Nov 2026; stock `qwen3.5:9b`, `gemma4:e4b`, `gemma4:12b`, `qwen2.5-coder:7b` (+ `-tuned`) also removed — uncensored/abliterated chat models only. No 30B/35B. Custom creates: `dusk-rainbow`, `satyr-v0.1-4b`, `hauhau-*` (incl. `hauhau-gemma4-12b`, replaced `gemma4-12b-heretic`), `gemmasutra-9b`, `hypernovasynth-12b`, `rocinante-x-12b` (replaced `unslopnemo-12b`), `impish-bloodmoon-12b`, `defiant-fable-9b` (trial vs `hauhau-qwen35`, Oct 2026: finishes thinking-mode answers where hauhau loops to the token cap; ~41 vs ~52 tok/s, Q5_K_M vs Q4_K_M; has a vision projector), and `*-tuned` / `joycaption-beta-one` (library or user tags + vendor samplers: use these names in frontends). Vision tags (`joycaption`, `minicpm-v4.6`, `moondream`) are in `loadModels`. Do not also pull the `hf.co/...` FROM names; `ollama-custom-models` removes those base tags after creating each alias (blobs stay, the alias references them).
- Custom aliases carry sampler presets as Modelfile `PARAMETER`s (Gemma 4 1.0/0.95/64, Qwen per card), taken from each model's card (UnslopNemo and Gemmasutra cards have none: DavidAU baseline `min_p 0.05`, `top_p 0.95`, `repeat_penalty 1.05`, `repeat_last_n 64`). Change them there, not in a frontend: Ollama's OpenAI `/v1` API only passes `temperature`, `top_p`, `presence_penalty`, `frequency_penalty`, `seed`, `stop` and max tokens, so `min_p` / `top_k` / repeat penalty from RisuAI, AIRI or llmcord over `/v1` are dropped. Open WebUI and RisuAI's native Ollama provider keep them.
- Ollama 0.40 picks the chat template itself: a model-family renderer if it has one; otherwise the Modelfile/registry Go `TEMPLATE`, unless the GGUF's embedded chat template supports more (e.g. tools), in which case llama-server's Jinja wins (`OLLAMA_GO_TEMPLATE` forces either way). For `hf.co/` pulls the registry layer can differ from the GGUF's template (Rocinante-X: registry is v7 `[SYSTEM_PROMPT]`, GGUF is v3 Tekken). Check with `/api/chat` + `"_debug_render_only": true` from a **fresh** load (`ollama stop` first); a runner started under an older Modelfile renders with a stale template.
- Removing an alias from `ollama.nix` does not delete it (no `syncModels`): `ollama rm` the alias and its `hf.co/...` FROM name.
- Ollama 0.40 has no DRY, XTC, Mirostat, tail-free, dynamic temperature or smoothing. Presets that need them (e.g. Impish's RP preset) only partly apply; the full set needs llama.cpp `llama-server` or KoboldCpp.
- `ollama-custom-models` stamps each alias with its Modelfile store path in `/var/lib/ollama-custom-models`; an edited Modelfile re-creates that alias on the next switch (first run after this change re-creates all of them once).

## w-okada gotchas

- Enable: `ai.wOkada` in `hosts/desktop/configuration.nix`
- One-time: `w-okada-setup` → venv under `~/.local/share/w-okada`
- Models: `w-okada-models` → **48 kHz** slot 0 by default. 32k/40k: `W_OKADA_MODELS=all`
- Setup installs `fairseq` (py311 fork) + `pyworld` — not in upstream `requirements.txt`; re-run setup if model pick crashes
- Start: `w-okada` (singleton user unit, Web UI :18888) — **unload Ollama first** on 12 GB VRAM
- Stop / restart: `w-okada --stop` then `w-okada` (or `systemctl --user restart w-okada`). Unit `TimeoutStopSec=10s` then SIGKILL — HIP children ignore TERM. Do not `systemd-run` a second copy
- Do **not** change Web UI **CHUNK** — dropdown is the worklet default (192), last entries go to **8192** and explode the PortAudio buffer. Server is Nix **128**; pick 128 only to sync the label
- Virtual mic: PipeWire graph in `w-okada.nix` — sinks + "Voice Changer Monitor" loopback exist only while the `w-okada` unit runs (`virtualMic.persistent` for always-on; `virtualMic.monitor.enable` toggles the loopback); WirePlumber links are always loaded
- **Server** audio mode in Web UI (not client) — client mode shows empty devices on Linux
- Output routing: `PULSE_SINK=VoiceChanger-Output` in `w-okada` (no route daemon)
- Auto routing: `w-okada-audio` or `ai.wOkada.audio.autoDefaults`
- Pitch: TUNE **+10..+14** in Web UI; disable Discord Krisp
- Tuning cheat sheet: `packages/w-okada/AGENTS.md`
- Start settings: CHUNK **128**, EXTRA **32768**, F0 **rmvpe**, Server Device, GAIN **1.0**; if `res` > `buf` try `rmvpe_onnx` / EXTRA **16384**
- Upstream Linux is clone+venv only (no HuggingFace Linux bundle); std Linux edition is Beatrice-only in v2.2+ — use **v1 server path** / git clone for **RVC on AMD**

### Venv breaks after nixos-rebuild (GC / Python store path change)

After `nh os switch` or `nix store gc`, the venv's Python symlink can point to a GC'd store path:
```
~/.local/share/w-okada/.venv/bin/python → /nix/store/<old-hash>-python3-3.11.16/bin/python  # broken
```
**Fix:** `rm -rf ~/.local/share/w-okada/.venv && git -C ~/.local/share/w-okada/src stash && w-okada-setup`
The git stash is needed because `w-okada-setup` does a `git pull` and the Nix wrapper patches `ServerDevice.py` on every start, leaving an unstaged change. Setup re-applies the patch itself so the stash is safe to discard.
The final `python -c "from fairseq..."` in setup will fail with `libzstd.so.1: cannot open shared object file` — that's expected (LD_LIBRARY_PATH not set in setup context). If it prints `RVC deps OK`, it's fine. If it exits 1 with libzstd error, the venv is still good — the runtime wrapper sets LD_LIBRARY_PATH correctly.

### Performance is [0, 0, 0, 0] — that's normal

The Web UI performance display always shows `[0, 0, 0, 0]`. This is intentional upstream — `enableMainprocessTimer = False` is hardcoded in `VoiceChangerV2.py`. It does **not** mean inference is broken or audio isn't flowing. Real inference timing (measured Sep 2026): **~167ms pipeline, ~170ms total** on a 48kHz model (RX 6700 XT). To check if audio is actually flowing: `pw-record --target VoiceChanger-Mic /tmp/test.wav && sleep 3 && ffmpeg -i /tmp/test.wav -af volumedetect -f null /dev/null 2>&1 | grep max_volume`.

### server audio start not auto-firing

The `apply-audio.py` script runs at unit start to seed `stored_setting.json` and trigger server audio via the w-okada API. If the API isn't ready yet (server still loading model), the call silently fails and server audio stays off — Web UI shows no conversion happening. Fix: open http://127.0.0.1:18888, click Start on the server audio panel. Or via API: `curl -s http://127.0.0.1:18888/update_settings -X POST -F "key=serverAudioStated" -F "val=1"`.

### Duplex stream patch in ServerDevice.py

PortAudio on PipeWire ALSA **cannot** run two separate half-duplex streams (InputStream + OutputStream) on device 11 simultaneously — the output callback holds the PipeWire graph lock and the input callback never fires, producing `[0,0,0,0]` with no audio conversion despite the graph looking correct. The Nix wrapper patches `ServerDevice.py` (`packages/w-okada/`) to use a single duplex `sd.Stream` when input and output are the same device. **Do not revert this patch** — without it, server audio appears to start but inference never runs.

### voiceChangerType is RVCr2, not RVC

All `.pth` models load as `RVCr2` (not `RVC`). The relevant inference code is `voice_changer/RVC/RVCr2.py`, not `RVC.py`. If debugging inference issues, patch `RVCr2.py`.

### Performance for gaming (VRAM contention)

RVC inference takes ~167ms on the 6700 XT with no other GPU load. When gaming simultaneously, VRAM contention can push this to 250ms+ causing audio glitches. Mitigation:
- Lower **Index Ratio** to 0.0–0.2 in the Web UI (cuts FAISS search cost; biggest win for large index models)
- Use **slot 6 — Zokax E-Girl** (48kHz, 190MB index) — the best gaming model: no resampy leak, lighter index than E-Girl
- Only slots 0 and 6 are 48kHz — all others (Sansin, Marcus, Daresiel, etc.) are 32kHz/40kHz and spawn a resampy worker that leaks RAM up to 16GB over a session
- `f0Detector = rmvpe_onnx` is faster than `rmvpe` on ROCm if inference is tight

### Running w-okada alongside CS2 (12GB VRAM, 128GB RAM)

**RAM:** Use only 48kHz models (Zokax E-Girl slot 6, E-Girl slot 0). 32kHz/40kHz models (Sansin, Marcus, Daresiel, Female, Amitaro, rvc_okiba) spawn a `resampy` multiprocessing worker that leaks memory — seen accumulating to 16GB over a session, which starves CS2 and causes crashes.

**VRAM:** CS2 uses 4–6GB, w-okada RVC uses 2–3GB — fits in 12GB but tight. Correct startup order:
```bash
w-okada --stop          # ensure clean slate
# launch CS2, wait for main menu
w-okada                 # start after CS2 has claimed its VRAM
# Web UI: select Zokax E-Girl (slot 6), Index Ratio 0.0–0.2, click Start
```
Starting w-okada before CS2 risks CS2 OOMing on launch. Starting after lets CS2 claim what it needs first and w-okada uses the remainder.

**GameMode** already unloads Ollama via `keep_alive=0` before CS2 (`gamemoderun %command%`). w-okada is not managed by GameMode — stop it manually if CS2 is stuttering or crashing.

### Microphone bleed / gibberish from others' voices

The Yeti X picks up audio bleeding from headphones. w-okada converts everything above the silence threshold — including other people's voices leaking through headphones. This produces distorted/robotic playback in the monitoring loopback. Fix: raise `S. Threshold` in the Web UI (try `0.001`), lower headphone volume, or use closed-back headphones.

## Voice gotchas

- `moss-tts-nano-fixed`, `chatterbox-tts-rocm` are **local Docker images** (not flake outputs). Fish is the `fish-audio-suite` flake input (github:kzndotsh/fish-audio-suite): `services.fish-audio-suite-proxy` plus the `fish-voice` CLI, both gated on `ai.voice.fish.enable`. The old Docker proxy and standalone voice agent are in local `archive/`
- Fish proxy: Open WebUI → OpenAI API → Fish native API (fish-audio-suite proxy, systemd service)
- `fish-voice` (duplex mic → LLM → Fish) reads only process env, `--env-file`, or `./.env`. The full voice config (`FISH_VOICE_ID`, LLM keys, tuning) is the suite repo's `.env`, so run `fish-voice --env-file <that file>`. Suite changes reach the desktop via `nix flake update fish-audio-suite`
- Chatterbox fights Ollama for GPU (~6–7 GB)

## Open WebUI gotchas

- `ENABLE_PERSISTENT_CONFIG=False` — env wins over Admin UI
- `ENABLE_IMAGE_PROMPT_GENERATION=False` — thinking models break JSON prompt parser
- `COMFYUI_WORKFLOW_NODES`: `type` + `node_ids` + `key` (not `field` + `node_id`)
- open-terminal key: `open-terminal.OPEN_TERMINAL_API_KEY` in `secrets/desktop.yaml`. The container is a shell, so give it no other secret
- open-terminal is a shell API: keep it on `127.0.0.1`. Docker-published ports bypass the NixOS firewall, and a `0.0.0.0` bind was reached by internet scanners through a router forward. In Open WebUI, point the integration at `http://localhost:8000`.

## OpenCode gotchas

- Config: tmpfiles symlink `~/.config/opencode/opencode.jsonc` — Kiro `apiKey` is `{file:/run/secrets/ai/PROXY_API_KEY}` (sops). Do not use `{env:PROXY_API_KEY}` — the login session does not have it. Only `claude-sonnet-4-6` is defined (1M context / 8192 output, `http://127.0.0.1:9000/v1`); add models in `opencode.nix`. No `ai.*` flag — always on via `modules/ai/default.nix`.
- Key rotation: `sops secrets/desktop.yaml`, then switch. sops-nix restarts kiro-gateway and llmcord; restart OpenCode yourself.

## Kiro Crew gotchas

- Enable: `ai.kirocrew.enable` in `hosts/desktop/configuration.nix` (on)
- Package: pinned wheel in `packages/kirocrew` (not nixpkgs, not `curl | sh`)
- Unit: **user** `kirocrew.service` (`systemctl --user start kirocrew`), or **system** `kirocrew.service` when `mullvad.enable` is on (desktop: on). Do not run `kirocrew service install` (writes `/etc/systemd` outside Nix)
- URL: http://127.0.0.1:5476 after the unit is up. Loopback only (Mullvad mode: host forwarder into the netns)
- Agent: wrapper sets `KIROCREW_KIRO_BIN` to nixpkgs `kiro-cli-unwrapped` (not the FHS `bwrap` wrapper — that cannot nest inside Crew's mount namespace). Login is the existing Builder ID under `~/.kiro`
- PATH: the user unit adds `/run/wrappers` and `/run/current-system/sw`, so the gateway sees `environment.systemPackages` (`git`, `gh`, …). It does not see `~/.local/bin`
- State: `~/.kiro/crew`. First start downloads the ~610 MB embedding model into `~/.kiro/crew/models/`
- This is not `kiro-gateway` (`:9000`, OpenCode / Anthropic proxy)

## kiro-gateway gotchas

- Binds `127.0.0.1:9000`; official API key env is `PROXY_API_KEY` (`ai` group in `secrets/desktop.yaml`). A new gateway variable must also be added to `envVars` in `kiro-gateway.nix`
- Boot: wait-online is off (`boot/power.nix`), so the startup token refresh can hit no DNS and exit 3. The unit restarts on 3 every 10s with no start limit; only exit 1 (missing key) counts as success. Don't put 3 back in `SuccessExitStatus`: the gateway then stays dead until a manual restart (daily-news and llmcord fail behind it)
- Kiro Crew confinement (`ai.kirocrew.confine`): user unit runs with `ProtectHome=tmpfs`. Read-write is `projectDirs` plus `stateDirs`; toolchains (`readOnlyDirs`) are read-only. `/run/secrets.d` is hidden: sops-nix files owned by the desktop user would otherwise be readable by agents. `/mnt`, `/tmp`, docker/libvirt/system-dbus sockets and `/run/user` are hidden because the desktop user is in `docker` and `libvirtd`. Git uses a Nix-written config (no signing). The nix daemon socket is hidden too (user is a nix trusted-user), so `nix` fails inside agents. Tor works via `127.0.0.1:9050` (`curl --socks5-hostname` or `torsocks`); the control socket stays hidden. Residual: full network incl. loopback, world-readable `/etc` and `/nix/store`, readable `~/.kiro/crew/config.json`. Do not point `InaccessiblePaths` at `/mnt/gdrive` (it triggers the automount).
- Kiro Crew project dirs: keep private paths out of git. List them under `kirocrew-projects` in `secrets/desktop.yaml` (`confine.projectDirsFile`; absolute, under `$HOME`, one per line, `#` comments). A systemd generator turns it into a `BindPaths=` drop-in (`kirocrew.service.d/50-projects.conf`); the system generator in Mullvad mode, the user generator otherwise. Lines with whitespace, `..` or outside `$HOME` are skipped (logged to the journal). Apply edits: switch, then `sudo systemctl daemon-reload && sudo systemctl restart kirocrew` (`--user` variants without Mullvad). `confine.projectDirs` is for public paths only.
- Kiro Crew direnv: `~/.local/share/direnv` is bound read-only, so approvals made on the desktop show inside Crew but `direnv allow` there fails (`read-only file system`). Run `direnv allow` outside Crew. Keep it read-only: a writable one lets an agent approve its own `.envrc` edit.
- Kiro Crew devshells: the confined unit sets `BASH_ENV` to a loader that sources the newest `.direnv/flake-profile-*.rc` above `$PWD` (output silenced, `TMPDIR` and `-e`/`-u` restored). `nix develop` cannot work there (daemon socket blocked) and direnv never hooks `bash -c`. The cache only refreshes when desktop direnv runs, so after a project `flake.nix` change `cd` into it outside Crew. Research runs with no project start in `~/.kiro/crew/session-workspaces/<id>` and get neither the devshell nor the project's steering.
- Kiro Crew via Mullvad (`ai.kirocrew.mullvad.enable`, `modules/ai/kirocrew-mullvad.nix`): the gateway becomes a **system** unit (runs as the desktop user) inside netns `crew`; its only default route is WireGuard from `mullvad-crew.conf` in `secrets/desktop.yaml` (Mullvad site, Linux, no kill switch). No LAN or host loopback access, so qBittorrent and Ollama are unreachable. Host forwarders: `127.0.0.1:5476` → dashboard, `10.200.0.1:9050` → Tor. The unit is `systemctl status kirocrew` (not `--user`); `mullvad-crew.service` owns the namespace. The desktop firewall allows all TCP ports, so the namespace is restricted by `iptables -I INPUT` rules in `kirocrew-mullvad.nix` (replies + `9050` only), not by `firewall.interfaces`. Residual: agents can still reach the dashboard on the namespace's own `127.0.0.1:5476`. `kirocrew token` from a normal shell fails (403, namespace mismatch by design); use `kirocrew-token [--ttl 2h]` (sudo + nsenter into the gateway). Do not enable before the conf exists: `kirocrew` binds to `mullvad-crew` and will not start without it.
- Kiro Crew tunnel: `ai.kirocrew.tunnel.enable` → user unit `cloudflared-crew` → `crew.kzn.sh`, gated by Cloudflare Access (`infra/access.nix`). Creds from `vps-tunnels-sync`. Never expose `:5476` without Access: the agent has shell access.
- `kiro-gateway` is a **system** unit; named tunnel `cloudflared-kiro` → `kiro.kzn.sh` is a **user** unit (creds from `nix run .#vps-tunnels-sync`)
- Tunnel user units (`cloudflared-kiro`, `-crew`, `-files`) use `Restart=always`: cloudflared exits 0 on SIGTERM, so `on-failure` left them dead after a stray kill. A hand-made `~/.config/systemd/user/cloudflared-*.service` shadows the Nix unit in `/etc/systemd/user`; don't create one
- Patches: `packages/kiro-gateway/patch-cursor.py`

## RisuAI gotchas

- Enable: `ai.risuai.enable` in `hosts/desktop/configuration.nix`
- Unit: **`docker-risuai`** (oci-containers). Data: `/var/lib/risuai` → `/app/save`
- URL: http://127.0.0.1:6001 after `systemctl start docker-risuai`
- Port is published as `127.0.0.1:${port}:6001` (loopback only, like AIRI); the desktop firewall allows all ports, so keep the prefix
- Ollama: UI → Ollama (local) / `ollama-hosted`, URL `http://127.0.0.1:11434`, model from `ollama list`
- Alternate OpenAI-compatible: custom/reverse_proxy → `http://127.0.0.1:11434/v1/...` + placeholder key
- TTS later: RisuAI built-in TTS and/or `ai.voice` OpenAI-compatible backends — not wired in Nix yet
- Image: `risuai:local` via `packages/risuai/build.sh` (not GHCR `latest`, which always shows the Legal documents popup)

## AIRI gotchas

- Enable: `ai.airi.enable` in `hosts/desktop/configuration.nix`
- Unit: **`docker-airi`** (oci-containers). Image: `airi:local` via `packages/airi/build.sh` (static nginx; pinned `v0.11.3`; GHCR `latest` needs auth)
- URL: http://127.0.0.1:6100 after `systemctl start docker-airi`
- Providers are **in-browser** (localStorage), not container env: OpenRouter / Ollama `http://127.0.0.1:11434/v1` / Fish via `http://127.0.0.1:8849/v1` (start `fish-audio-suite-proxy`)
- Desktop Tamagotchi (preferred for voice/overlay): extracted `.deb` + `packages/airi/fhs.nix` (see `packages/airi/AGENTS.md`); `nix run github:moeru-ai/airi` fails
- Docker web is secondary for browser access only
- Browser: Chromium-based with WebGPU preferred for Live2D/VRM stage

## Benchmarks & evaluations (Oct 2026)

Measured on this host. Links: [`docs/resources.md`](../../docs/resources.md#ai-local-models).

### Ollama ROCm vs llama.cpp Vulkan

UnslopNemo 12B Q4_K_M, full offload, flash attention, q8_0 KV, `llama-bench` from nixpkgs `llama-cpp-vulkan` / `llama-cpp-rocm` (v0.6.0) vs Ollama 0.40.3 (`ollama-rocm`):

| Test | Vulkan | ROCm (llama.cpp) | Ollama ROCm |
|------|-------:|-----------------:|------------:|
| pp512 | 672 | 617 | ~560 |
| tg128 | 46.8 | 44.4 | 42–45 |
| pp4096 | 601 | 567 | — |
| tg128 @ 4k depth | **42.6** | 36.4 | — |

- Vulkan wins decode by 5–17%, and the gap grows with context depth. ROCm only ties on prefill at depth. Matches the upstream gfx1031 report (llama.cpp #26702) on decode; its ROCm 8k-prefill win is IQ4_NL-specific (see below)
- No matrix cores on RDNA2 (`matrix cores: none`), so the big Vulkan gains reported for RDNA3/4 don't apply here
- Cheapest switch if ever wanted: `ollamaPkg = pkgs.ollama-vulkan` (drops `rocmOverrideGfx` + `HSA_NO_SCRATCH_RECLAIM` VRAM tax). `ollama-rocm` ships only `lib/ollama/rocm_v7_2`, so `OLLAMA_VULKAN=1` alone does nothing
- Ollama blobs are plain GGUF (`ollama show --modelfile <name>` → `FROM /var/lib/ollama/models/blobs/…`), but root-only (DynamicUser). `sudo cat` a copy for llama.cpp tests instead of re-downloading

### Ollama Vulkan vs Ollama ROCm (29 Oct 2026)

Both Ollama 0.40.6, Rocinante-X 12B Q4_K_M, same service env (FA, q8_0 KV, 8k ctx), raw `/api/generate`, `num_gpu 99`, mean of 3 after warmup. Vulkan ran as a second server on `:11435` against a scratch copy of the blob.

| Test | Ollama Vulkan | Ollama ROCm |
|------|--------------:|------------:|
| pp ~580 tok | **652** | 612 |
| tg128 | **45.3** | 40.2 |
| pp ~4.6k tok | **580** | 520 |
| tg128 @ 4.6k depth | **42.0** | 36.4 |

- Vulkan through Ollama matches raw llama.cpp Vulkan; +13–15% decode, +7–12% prefill over current ROCm
- ~7.6k-token prefill: tie (530 vs 533); decode after it 40.2 vs 33.9. Upstream #26702's +84% ROCm 8k prefill was Gemma 4 IQ4_NL — all our tags are K-quants, so it doesn't carry over
- Ollama #19201 (RDNA2 + RADV, ~30× tg drop on repeated prompts with `--cache-ram`) does **not** reproduce here: identical repeats and 4-turn chat held ~45 t/s with prefix reuse. Workaround if it ever appears: `LLAMA_ARG_CACHE_RAM=0`
- **Gotcha:** without `num_gpu 99`, Vulkan's llama-server auto-fit keeps a 1 GiB free margin and with ~3.9 GB of VRAM already used by the desktop it left 2/41 layers on CPU → tg **25 / 20 t/s**. A switch needs `PARAMETER num_gpu 99` (or `LLAMA_ARG_FIT_TARGET` lowered) or it is slower than ROCm
- Avoid IQ-quant GGUFs if on Vulkan — their prefill is where ROCm wins big
- Untested on Vulkan: vision tags (joycaption / minicpm-v / moondream mmproj), `qwen3-embedding` for Open WebUI RAG, and VRAM detection under the service's DynamicUser sandbox (Ollama docs: Vulkan free-VRAM read may need caps/root; the test ran as the desktop user)
- Mesa RADV bumps on nixpkgs-unstable now move LLM perf; re-bench after big Mesa updates
- Switching only moves Ollama — ComfyUI, Chatterbox, w-okada, Higgs are PyTorch and stay ROCm
- Still on ROCm (Oct 2026). Repro: second `ollama-vulkan serve` on `:11435` with the service env, `ollama create bench` from a blob copy, time `/api/generate` with unique-prefix prompts (defeats prefix cache), then the same against `:11434`

### Bleeding-edge builds & speculative decoding (same model, q8_0 KV, flash attention)

| Build | pp4096 | tg128 | pp4096 @ 4k | tg128 @ 4k |
|-------|-------:|------:|------------:|-----------:|
| Lemonade `llamacpp-rocm` b1347 gfx103X (TheRock ROCm 10.2 nightly) | 586 | 42.7 | **500** | 33.5 |
| nixpkgs llama.cpp ROCm | 567 | 42.7 | 481 | 36.4 |
| nixpkgs llama.cpp Vulkan | **601** | **45.7** | 469 | **42.6** |

- Lemonade gfx103X runs natively as gfx1031 (no `HSA_OVERRIDE_GFX_VERSION`), Ubuntu zip works via nix-ld with `LD_LIBRARY_PATH=<unzip dir>`. Slightly better prefill, worse deep decode — not worth it over Vulkan
- llama-server speculative decoding (Vulkan, 256-token RP replies): `ngram-mod` = no gain on fresh text (44.9 vs 45.5 t/s); only speeds up text already seen. Mistral-Small-3.1-DRAFT-0.5B is **vocab-incompatible** with Nemo 12B finetunes (server refuses it); no small Nemo-tokenizer draft known
- RDNA2 fork "+75%" claims come from model-specific MTP/draft setups, not kernels — don't expect them on Nemo/Gemma RP GGUFs

### Higgs Audio v3 TTS (bosonai/higgs-tts-3-4b)

- Official serving (SGLang-Omni / vLLM-Omni) is CUDA-only. Ran on ROCm via the community ComfyUI node's `native.py` (Saganaki22/Higgs_v3-TTS-ComfyUI) in a throwaway venv (torch 2.11.0+rocm7.1, transformers 5.5.0)
- **bf16 is ~8× slower than fp16** on gfx1030 (no bf16 hardware path): RTF ~11.5. fp16 LM + fp32 codec: **RTF 4–5**, 8.6 GB peak VRAM, finite audio
- Verdict: OK for offline clips, too slow for realtime voice-call RP on this card. Voice/accent come only from a reference clip (+ transcript); no text voice description, no presets locally. 43 inline tags (emotion/prosody/style/sfx)
- License: research / non-commercial (creator grant with attribution); no cloning without consent

## See also

- [`modules/hardware/`](../hardware/) — AMDGPU, ROCm, LACT
- [`modules/gaming/AGENTS.md`](../gaming/AGENTS.md) — GameMode, CS2 launch options
- [`packages/kiro-gateway/`](../../packages/kiro-gateway/)
