# Local voice backends — whisper.cpp STT (ROCm) + Kokoro TTS, for any client (no MCP glue here).
#
# Submodules: stt. Kokoro is not here: it is the existing ai.voice.kokoro container.
{ config, lib, ... }:
{
  imports = [
    ./stt.nix
  ];

  options.voice.enable = lib.mkEnableOption "local voice backends (whisper.cpp STT, Kokoro TTS)";

  config = lib.mkIf config.voice.enable {
    assertions = [
      {
        assertion = config.ai.voice.kokoro.enable;
        message = "voice.enable needs ai.voice.kokoro.enable (Kokoro TTS on 127.0.0.1:8880)";
      }
    ];
  };
}
