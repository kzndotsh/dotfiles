# Night light: wl-gammarelay-rs holds Sway's gamma over D-Bus; `nightlight` drives it for Waybar and the shell.
# Starts neutral (6500K, 100%) every session and never warms on its own. Keep it manual.
{ pkgs, ... }:
let
  relay = pkgs.wl-gammarelay-rs;

  nightlight = pkgs.writeShellApplication {
    name = "nightlight";
    runtimeInputs = [
      relay
      pkgs.systemd
      pkgs.coreutils
      pkgs.gawk
    ];
    text = ''
      neutral=6500
      step=100
      bstep=0.05
      # Floor so a stray scroll can't black out the screen.
      bmin=0.30
      state="''${XDG_STATE_HOME:-$HOME/.local/state}/nightlight"

      call() { busctl --user -- call rs.wl-gammarelay / rs.wl.gammarelay "$@"; }
      setp() { busctl --user -- set-property rs.wl-gammarelay / rs.wl.gammarelay "$@"; }
      getp() { busctl --user -- get-property rs.wl-gammarelay / rs.wl.gammarelay "$1" | awk '{print $2}'; }

      usage() {
        cat <<EOF
      usage: nightlight <command>
        warmer | cooler       temperature -/+ ''${step}K
        set <kelvin>          set temperature (1000-10000)
        toggle                switch between neutral (''${neutral}K) and your last warm setting
        dimmer | brighter     brightness -/+ 5% (floor 30%)
        reset                 ''${neutral}K and 100%
        status                print current values
        waybar [temp|bright]  stream JSON for a Waybar module
      EOF
      }

      case "''${1:-status}" in
        warmer) call UpdateTemperature n "-$step" ;;
        cooler) call UpdateTemperature n "$step" ;;
        set) setp Temperature q "''${2:?kelvin}" ;;
        toggle)
          t=$(getp Temperature)
          if [ "$t" -eq "$neutral" ]; then
            setp Temperature q "$(cat "$state/warm" 2>/dev/null || echo 5500)"
          else
            mkdir -p "$state"
            echo "$t" >"$state/warm"
            setp Temperature q "$neutral"
          fi
          ;;
        brighter) call UpdateBrightness d "$bstep" ;;
        dimmer)
          b=$(getp Brightness)
          setp Brightness d "$(awk -v b="$b" -v s="$bstep" -v m="$bmin" 'BEGIN { n = b - s; if (n < m) n = m; printf "%.2f", n }')"
          ;;
        reset)
          setp Temperature q "$neutral"
          setp Brightness d 1
          ;;
        status) echo "$(getp Temperature)K $(awk -v b="$(getp Brightness)" 'BEGIN { printf "%d", b * 100 + 0.5 }')%" ;;
        waybar)
          # Two modules: Waybar has no shift+scroll, so brightness gets its own scroll target.
          wl-gammarelay-rs watch '{t} {bp}' | while read -r t b; do
            case "''${2:-temp}" in
              temp)
                if [ "$t" -eq "$neutral" ]; then label="N off"; else label="N ''${t}K"; fi
                tip="Night light: ''${t}K\\nScroll up: cooler, down: warmer\\nClick: neutral / last warm\\nMiddle-click: reset all"
                ;;
              bright)
                label="B ''${b}%"
                tip="Brightness: ''${b}%\\nScroll up: brighter, down: dimmer (floor 30%)\\nMiddle-click: reset all"
                ;;
            esac
            printf '{"text":"%s","tooltip":"%s"}\n' "$label" "$tip"
          done
          ;;
        -h | --help | help) usage ;;
        *)
          usage >&2
          exit 2
          ;;
      esac
    '';
  };
in
{
  environment.systemPackages = [
    relay
    nightlight
  ];

  systemd.user.services.wl-gammarelay = {
    description = "Display color temperature and brightness over D-Bus";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "dbus";
      BusName = "rs.wl-gammarelay";
      ExecStart = "${relay}/bin/wl-gammarelay-rs run";
      Restart = "on-failure";
      RestartSec = 2;
    };
  };
}
