# AGENTS.md — voice

> Scope: `modules/voice` — inherits [`AGENTS.md`](../../AGENTS.md) unless noted.

Free, fully local voice backends on **`ikigai` only**: whisper.cpp (STT, ROCm) and Kokoro (TTS), OpenAI-compatible on loopback for any client (kaizen's own voice tool). VoiceMode MCP was removed 2026-12-15. Option: `voice.enable`.

## Quick facts

- **Verify:** `nix build .#nixosConfigurations.ikigai.config.system.build.toplevel`
- STT `127.0.0.1:2022` (`/v1/audio/transcriptions`), TTS `127.0.0.1:8880` (`/v1/audio/speech`); both loopback, both on demand.

## Files

| File | Role |
|------|------|
| `default.nix` | `voice.enable`, imports, asserts `ai.voice.kokoro.enable` |
| `stt.nix` | `whisper-server` **user** unit from `pkgsRocm.whisper-cpp`, model `ggml-large-v3-turbo-q5_0` (fetchurl); `voice.stt.{port,language,autoStart}` |

Kokoro is **not** defined here: it is the `kokoro-tts` container in [`../ai/voice.nix`](../ai/voice.nix) (shared with Open WebUI), image pinned to `v0.10.0`.

## Use

```sh
systemctl --user start whisper-server   # STT (GPU)
sudo systemctl start docker-kokoro-tts  # TTS (CPU)
```

## Gotchas

- **ROCm:** `pkgsRocm.whisper-cpp` is cached and has a native gfx1031 backend; no `HSA_OVERRIDE_GFX_VERSION`. Do not use `whisper-cpp.override { rocmSupport = true; }` (uncached, long ROCm build).
- **VRAM:** the q5_0 model is ~0.6 GB; fine next to Ollama. Swap to the full `ggml-large-v3-turbo.bin` (1.6 GB) by changing `url` + `hash` in `stt.nix`.
- **Fish** (cloud, `ai.voice.fish`) is the paid TTS alternative on `:8849/v1`.
