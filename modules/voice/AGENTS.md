# AGENTS.md — voice

> Scope: `modules/voice` — inherits [`AGENTS.md`](../../AGENTS.md) unless noted.

Free, fully local voice loop for Claude Code on **`ikigai` only**: whisper.cpp (STT, ROCm) → Claude Code → Kokoro (TTS), glued by the VoiceMode MCP server. No cloud fallback (`OPENAI_API_KEY` is unset by the wrapper). Option: `voice.enable`.

## Quick facts

- **Verify:** `nix build .#nixosConfigurations.ikigai.config.system.build.toplevel`
- STT `127.0.0.1:2022` (`/v1/audio/transcriptions`), TTS `127.0.0.1:8880` (`/v1/audio/speech`); both loopback, both on demand.

## Files

| File | Role |
|------|------|
| `default.nix` | `voice.enable`, imports, asserts `ai.voice.kokoro.enable` |
| `stt.nix` | `whisper-server` **user** unit from `pkgsRocm.whisper-cpp`, model `ggml-large-v3-turbo-q5_0` (fetchurl); `voice.stt.{port,language,autoStart}` |
| `voicemode.nix` | `voicemode` wrapper: pinned PyPI `voice-mode` via `uvx`; `voice.voicemode.{version,voice}` |

Kokoro is **not** defined here: it is the `kokoro-tts` container in [`../ai/voice.nix`](../ai/voice.nix) (shared with Open WebUI), image pinned to `v0.10.0`.

## Use

```sh
systemctl --user start whisper-server   # STT (GPU)
sudo systemctl start docker-kokoro-tts  # TTS (CPU)
claude                                   # then ask: "use the voicemode converse tool and talk with me"
```

## Gotchas

- **ROCm:** `pkgsRocm.whisper-cpp` is cached and has a native gfx1031 backend; no `HSA_OVERRIDE_GFX_VERSION`. Do not use `whisper-cpp.override { rocmSupport = true; }` (uncached, long ROCm build).
- **VRAM:** the q5_0 model is ~0.6 GB; fine next to Ollama. Swap to the full `ggml-large-v3-turbo.bin` (1.6 GB) by changing `url` + `hash` in `stt.nix`.
- **VoiceMode packaging:** not in nixpkgs. The wrapper runs `uvx --from voice-mode==<version>` in a uv-managed Python 3.12 (compiled wheels load via nix-ld); `libportaudio` comes from a process-local `LD_LIBRARY_PATH`. First run downloads Python + wheels into `~/.cache/uv` and `~/.local/share/uv`. Bump: change `voice.voicemode.version`.
- **Mise vs uv:** mise exports `UV_PYTHON_DOWNLOADS=never`; the wrapper overrides it for itself only.
- **Do not** run `voicemode service install` / `voicemode whisper|kokoro install`: Nix owns the services.
- **Claude Code registration** is imperative (Claude owns its JSON), once per config dir, user scope:
  `claude mcp add -s user voicemode -e VOICEMODE_TTS_BASE_URLS=http://127.0.0.1:8880/v1 -e VOICEMODE_STT_BASE_URLS=http://127.0.0.1:2022/v1 -e VOICEMODE_VOICES=af_sky -- /run/current-system/sw/bin/voicemode`
  (done 2026-12-12 in both; the name must precede `-e`; prefix `env -u CLAUDE_CONFIG_DIR` for `~/.claude`, `CLAUDE_CONFIG_DIR=~/.claude-2` for the other).
- **Fish** (cloud, `ai.voice.fish`) is the paid alternative; point `VOICEMODE_TTS_BASE_URLS` at `:8849/v1` to use it.
