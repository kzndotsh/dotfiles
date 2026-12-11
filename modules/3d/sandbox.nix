# blender-sandbox: Blender in bubblewrap, for running model-written Python (Blender MCP).
#
# Inside: HIP GPU (/dev/kfd, /dev/dri, /sys), Wayland + PipeWire sockets, read-only store,
# a persistent sandbox $HOME (~/.local/share/blender-sandbox) and one rw project dir
# (BLENDER_PROJECT, default ~/3d) bound at its real path so MCP file paths match.
# No network: --unshare-net. With threeD.blender.mcp.enable the add-on's TCP :9876 is
# bridged out over a unix socket (socat both sides), so the host's blender-mcp still
# reaches it on 127.0.0.1:9876 and nothing else crosses.
# Flatpak isn't an option: its sandbox breaks HIP (blender#120451).
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.threeD;
  mcp = cfg.blender.mcp.enable;
  inherit (pkgs.callPackage ../../packages/blender-mcp { }) addon;
  socat = lib.getExe pkgs.socat;

  # No /etc in the sandbox; the add-on binds "localhost", which needs a hosts file to resolve.
  hosts = pkgs.writeText "blender-sandbox-hosts" ''
    127.0.0.1 localhost
    ::1 localhost
  '';

  inner = pkgs.writeShellScript "blender-sandbox-inner" ''
    ${lib.optionalString mcp ''
      ${socat} UNIX-LISTEN:/run/mcp/blender.sock,fork,unlink-early TCP:127.0.0.1:9876 &
    ''}
    exec ${lib.getExe' cfg.blender.package "blender"} "$@"
  '';

  launcher = pkgs.writeShellApplication {
    name = "blender-sandbox";
    runtimeInputs = [
      pkgs.bubblewrap
      pkgs.coreutils
    ];
    text = ''
      project=''${BLENDER_PROJECT:-$HOME/3d}
      state=''${XDG_DATA_HOME:-$HOME/.local/share}/blender-sandbox
      mkdir -p "$project" "$state/home"
      project=$(realpath "$project")
      rt=$(mktemp -d "$XDG_RUNTIME_DIR/blender-sandbox.XXXXXX")

      ${lib.optionalString mcp ''
        ${socat} TCP-LISTEN:9876,bind=127.0.0.1,fork,reuseaddr UNIX-CONNECT:"$rt/blender.sock" &
        bridge=$!
      ''}
      cleanup() {
        ${lib.optionalString mcp ''kill "$bridge" 2>/dev/null || true''}
        rm -rf "$rt"
      }
      trap cleanup EXIT

      opt=()
      [ -e /dev/kfd ] && opt+=(--dev-bind /dev/kfd /dev/kfd)
      [ -S "$XDG_RUNTIME_DIR/pipewire-0" ] && opt+=(--ro-bind "$XDG_RUNTIME_DIR/pipewire-0" "$XDG_RUNTIME_DIR/pipewire-0")

      bwrap \
        --unshare-all \
        --die-with-parent \
        --new-session \
        --clearenv \
        --ro-bind /nix/store /nix/store \
        --ro-bind /run/opengl-driver /run/opengl-driver \
        --ro-bind /etc/fonts /etc/fonts \
        --ro-bind ${hosts} /etc/hosts \
        --ro-bind /run/current-system/sw/share/icons /run/current-system/sw/share/icons \
        --ro-bind /sys /sys \
        --proc /proc \
        --dev /dev \
        --dev-bind /dev/dri /dev/dri \
        --tmpfs /tmp \
        --tmpfs "$XDG_RUNTIME_DIR" \
        --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
        --bind "$rt" /run/mcp \
        --bind "$state/home" "$HOME" \
        --bind "$project" "$project" \
        --chdir "$project" \
        "''${opt[@]}" \
        --setenv HOME "$HOME" \
        --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
        --setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY" \
        --setenv LANG "''${LANG:-C.UTF-8}" \
        --setenv XCURSOR_THEME "''${XCURSOR_THEME:-}" \
        --setenv XCURSOR_PATH /run/current-system/sw/share/icons \
        --setenv XCURSOR_SIZE "''${XCURSOR_SIZE:-24}" \
        ${lib.optionalString mcp "--setenv BLENDER_SYSTEM_EXTENSIONS ${addon}"} \
        -- ${inner} "$@"
    '';
  };

  desktopItem = pkgs.makeDesktopItem {
    name = "blender-sandbox";
    desktopName = "Blender (sandboxed)";
    genericName = "3D modeler";
    comment = "Blender in bubblewrap: no network, only ~/3d writable";
    exec = "blender-sandbox %f";
    icon = "blender";
    categories = [
      "Graphics"
      "3DGraphics"
    ];
    mimeTypes = [ "application/x-blender" ];
  };
in
{
  options.threeD.blender.sandbox.enable = lib.mkEnableOption "blender-sandbox (bubblewrap launcher)";

  config = lib.mkIf (cfg.enable && cfg.blender.enable && cfg.blender.sandbox.enable) {
    environment.systemPackages = [
      launcher
      desktopItem
    ];
  };
}
