# Safe Eyes — enforced breaks: 20 s look-away every 20 min, 15 min lockout every 2 h.
# safeeyes.json is upstream 3.5.0 defaults plus: strict breaks, no postpone, no tray disable,
# swaylock after the long break. safeeyes-call-pause disables breaks while the mic or camera is in use.
{ config, pkgs, ... }:
let
  home = config.my.home;
  user = config.my.username;

  # Plugin deps the nixpkgs wrapper lacks: pw-play (audible alert), swayidle (smart pause on Sway),
  # croniter (health stats). Baked into the wrapper so tray/CLI launches see them too.
  safeeyes = pkgs.safeeyes.overridePythonAttrs (old: {
    dependencies = old.dependencies ++ [ pkgs.python3Packages.croniter ];
    # nixpkgs leaves icons + .desktop inside site-packages; the tray item sends only an icon name
    # (empty IconThemePath), so Waybar needs them in share/icons to draw it.
    postInstall = (old.postInstall or "") + ''
      platform=$(echo $out/lib/python*/site-packages/safeeyes/platform)
      mkdir -p $out/share/applications
      cp -r $platform/icons $out/share/
      cp $platform/io.github.slgobinath.SafeEyes.desktop $out/share/applications/
    '';
    preFixup = old.preFixup + ''
      makeWrapperArgs+=(--prefix PATH : ${
        pkgs.lib.makeBinPath [
          pkgs.pipewire
          pkgs.swayidle
        ]
      })
    '';
  });

  # "Open" is not "in use": Firefox keeps /dev/video* open with no stream, so ask the driver instead.
  # REQBUFS(count=0) allocates nothing but fails EBUSY while another handle is streaming.
  camBusy = pkgs.writers.writePython3Bin "safeeyes-cam-busy" { } ''
    import errno
    import fcntl
    import glob
    import os
    import struct
    import sys

    VIDIOC_REQBUFS = 0xC0145608  # _IOWR('V', 8, struct v4l2_requestbuffers)
    busy = []
    for dev in sorted(glob.glob("/dev/video*")):
        try:
            fd = os.open(dev, os.O_RDWR | os.O_NONBLOCK)
        except OSError:
            continue
        try:
            req = bytearray(struct.pack("IIIIB3x", 0, 1, 1, 0, 0))
            fcntl.ioctl(fd, VIDIOC_REQBUFS, req)
        except OSError as e:
            if e.errno == errno.EBUSY:
                busy.append(dev)
        finally:
            os.close(fd)
    print(" ".join(busy))
    sys.exit(0 if busy else 1)
  '';

  callPause = pkgs.writeShellApplication {
    name = "safeeyes-call-pause";
    runtimeInputs = [
      safeeyes
      pkgs.pipewire
      pkgs.jq
      camBusy
      pkgs.systemd
    ];
    text = ''
      # Running capture stream = mic in use. Skip peak meters and desktop-audio (sink monitor) capture.
      mic_busy() {
        pw-dump 2>/dev/null | jq -e 'any(.[]; .type == "PipeWire:Interface:Node"
          and .info.props["media.class"] == "Stream/Input/Audio"
          and .info.state == "running"
          and ((.info.props["stream.monitor"] // false) | tostring) != "true"
          and ((.info.props["stream.capture.sink"] // false) | tostring) != "true")' >/dev/null
      }

      cam_busy() {
        safeeyes-cam-busy >/dev/null
      }

      # `safeeyes --disable/--enable` exit 0 even with no instance, so check its D-Bus name instead.
      running() {
        busctl --user status io.github.slgobinath.SafeEyes >/dev/null 2>&1
      }

      # Only act on transitions so a manual `safeeyes --disable` outside a call is left alone.
      paused=0
      while true; do
        if mic_busy || cam_busy; then
          if ((paused == 0)) && running; then
            safeeyes --disable >/dev/null 2>&1 || true
            paused=1
            echo "mic/camera in use: breaks paused"
          fi
        elif ((paused == 1)); then
          safeeyes --enable >/dev/null 2>&1 || true
          paused=0
          echo "mic/camera idle: breaks resumed"
        fi
        sleep 10
      done
    '';
  };
in
{
  # Own unit instead of services.safeeyes: the upstream module hardcodes pkgs.safeeyes and this flake's
  # pkgs is read-only (no overlays), so it could not pick up the plugin deps below.
  environment.systemPackages = [ safeeyes ];

  systemd = {
    user.services.safeeyes = {
      description = "Safe Eyes break reminders";
      wantedBy = [ "graphical-session.target" ];
      partOf = [ "graphical-session.target" ];
      startLimitIntervalSec = 350;
      startLimitBurst = 10;
      serviceConfig = {
        ExecStart = "${safeeyes}/bin/safeeyes";
        Restart = "on-failure";
        RestartSec = 3;
      };
    };

    # BindsTo + WantedBy safeeyes: restarts with Safe Eyes, so `paused` never outlives the instance it paused.
    user.services.safeeyes-call-pause = {
      description = "Pause Safe Eyes while the mic or camera is in use";
      wantedBy = [ "safeeyes.service" ];
      bindsTo = [ "safeeyes.service" ];
      after = [ "safeeyes.service" ];
      serviceConfig = {
        ExecStart = "${callPause}/bin/safeeyes-call-pause";
        Restart = "on-failure";
        RestartSec = 5;
      };
    };

    # Safe Eyes rewrites its config, so copy a writable file instead of linking the read-only store path.
    # `C` only copies when the file is missing: delete ~/.config/safeeyes/safeeyes.json to pick up edits here.
    tmpfiles.rules = [
      "d ${home}/.config/safeeyes 0755 ${user} users -"
      "C ${home}/.config/safeeyes/safeeyes.json 0644 ${user} users - ${./safeeyes.json}"
    ];
  };
}
