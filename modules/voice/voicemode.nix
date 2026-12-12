# VoiceMode MCP server (voice.voicemode) — wrapper around PyPI `voice-mode`.
#
# Not in nixpkgs (fastmcp 3.x, webrtcvad-wheels, ...), so uv runs a pinned version in a
# uv-managed standalone Python; its compiled wheels load through nix-ld (programs/nix-ld.nix).
# Only libportaudio needs help, and only for this process (no global LD_LIBRARY_PATH).
# Nix owns the backends, so VoiceMode's own `service install` is never used.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.voice;

  voicemode = pkgs.writeShellApplication {
    name = "voicemode";
    runtimeInputs = [
      pkgs.uv
      pkgs.ffmpeg-headless
    ];
    text = ''
      export LD_LIBRARY_PATH=${lib.makeLibraryPath [ pkgs.portaudio ]}
      # Mise pins UV_PYTHON_DOWNLOADS=never; this tool needs its own managed Python.
      export UV_PYTHON_DOWNLOADS=automatic
      # Local-only by design: never fall back to OpenAI.
      unset OPENAI_API_KEY
      export VOICEMODE_TTS_BASE_URLS="''${VOICEMODE_TTS_BASE_URLS:-http://127.0.0.1:8880/v1}"
      export VOICEMODE_STT_BASE_URLS="''${VOICEMODE_STT_BASE_URLS:-http://127.0.0.1:${toString cfg.stt.port}/v1}"
      export VOICEMODE_VOICES="''${VOICEMODE_VOICES:-${cfg.voicemode.voice}}"
      exec uvx --python 3.12 --python-preference only-managed \
        --from voice-mode==${cfg.voicemode.version} voice-mode "$@"
    '';
  };
in
{
  options.voice.voicemode = {
    version = lib.mkOption {
      type = lib.types.str;
      default = "9.2.1";
      description = "PyPI `voice-mode` version run by the wrapper";
    };
    voice = lib.mkOption {
      type = lib.types.str;
      default = "af_sky";
      description = "Kokoro voice name";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ voicemode ];
  };
}
