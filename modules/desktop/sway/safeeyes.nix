# Safe Eyes — enforced breaks: 20 s look-away every 20 min, 15 min lockout every 2 h.
# safeeyes.json is upstream 3.5.0 defaults plus: strict breaks, no postpone, no tray disable,
# swaylock after the long break. safeeyes-call-pause disables breaks while the mic or camera is in use.
{ config, pkgs, ... }:
let
  home = config.my.home;
  user = config.my.username;

  callPause = pkgs.writeShellApplication {
    name = "safeeyes-call-pause";
    runtimeInputs = with pkgs; [
      pipewire
      jq
      findutils
      safeeyes
      systemd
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

      # Same signal as wl-video-idle-inhibit: any /dev/video* open (PipeWire, browser, OBS virtual cam).
      cam_busy() {
        [[ -n $(find /proc/[0-9]*/fd -maxdepth 1 -lname '/dev/video*' -print -quit 2>/dev/null) ]]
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
  # Upstream module adds the package + a user service on graphical-session.target.
  services.safeeyes.enable = true;

  # BindsTo + WantedBy safeeyes: restarts with Safe Eyes, so `paused` never outlives the instance it paused.
  systemd.user.services.safeeyes-call-pause = {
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
  systemd.tmpfiles.rules = [
    "d ${home}/.config/safeeyes 0755 ${user} users -"
    "C ${home}/.config/safeeyes/safeeyes.json 0644 ${user} users - ${./safeeyes.json}"
  ];
}
