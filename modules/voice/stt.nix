# whisper.cpp server (voice.stt) — OpenAI-compatible STT on 127.0.0.1:2022.
#
# pkgsRocm.whisper-cpp is on cache.nixos.org (HIP/hipBLAS, native gfx1031, so no
# HSA_OVERRIDE_GFX_VERSION, same as Blender). User unit so the mic/GPU session is the login one.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.voice;
  whisper = pkgs.pkgsRocm.whisper-cpp;

  # q5_0 keeps the model ~0.6 GB so it coexists with Ollama in 12 GB VRAM.
  model = pkgs.fetchurl {
    url = "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-large-v3-turbo-q5_0.bin";
    hash = "sha256-OUIhcJzVrR9AxG5gMcphvOiJMebgiMGIKUxtWlX/p+I=";
  };
in
{
  options.voice.stt = {
    port = lib.mkOption {
      type = lib.types.port;
      default = 2022;
      description = "whisper-server port (loopback only)";
    };
    language = lib.mkOption {
      type = lib.types.str;
      default = "en";
      description = "Spoken language passed to whisper-server (`auto` to detect)";
    };
    autoStart = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Start whisper-server at login (default: on demand, like the other voice backends)";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ whisper ];

    systemd.user.services.whisper-server = {
      description = "whisper.cpp STT server (OpenAI-compatible, ROCm)";
      wantedBy = lib.mkIf cfg.stt.autoStart [ "default.target" ];
      # --convert shells out to ffmpeg for non-WAV uploads.
      path = [ pkgs.ffmpeg-headless ];
      serviceConfig = {
        ExecStart = lib.escapeShellArgs [
          "${whisper}/bin/whisper-server"
          "--host"
          "127.0.0.1"
          "--port"
          (toString cfg.stt.port)
          "--inference-path"
          "/v1/audio/transcriptions"
          "--model"
          "${model}"
          "--language"
          cfg.stt.language
          "--convert"
        ];
        # --convert writes each upload to ./<tmp>.wav; cwd would be the hidden $HOME.
        WorkingDirectory = "/tmp";
        Restart = "on-failure";
        RestartSec = 3;
        # Loopback-only server: no reason to see $HOME or open other sockets.
        NoNewPrivileges = true;
        PrivateTmp = true;
        ProtectHome = true;
        ProtectSystem = "strict";
        RestrictAddressFamilies = [
          "AF_UNIX"
          "AF_INET"
          "AF_INET6"
        ];
      };
    };
  };
}
