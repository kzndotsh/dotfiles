# Local voice loop for Claude Code — whisper.cpp STT (ROCm) + Kokoro TTS + VoiceMode MCP.
#
# Submodules: stt voicemode. Kokoro is not here: it is the existing ai.voice.kokoro container.
{ config, lib, ... }:
{
  imports = [
    ./stt.nix
    ./voicemode.nix
  ];

  options.voice.enable = lib.mkEnableOption "local voice loop for Claude Code (whisper.cpp STT, Kokoro TTS, VoiceMode)";

  config = lib.mkIf config.voice.enable {
    assertions = [
      {
        assertion = config.ai.voice.kokoro.enable;
        message = "voice.enable needs ai.voice.kokoro.enable (Kokoro TTS on 127.0.0.1:8880)";
      }
    ];
  };
}
