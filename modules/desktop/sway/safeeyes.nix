# Safe Eyes — enforced breaks: 20 s look-away every 20 min, 15 min lockout every 2 h.
# safeeyes.json is upstream 3.5.0 defaults plus: strict breaks, no postpone, no tray disable,
# swaylock after the long break.
{ config, ... }:
let
  home = config.my.home;
  user = config.my.username;
in
{
  # Upstream module adds the package + a user service on graphical-session.target.
  services.safeeyes.enable = true;

  # Safe Eyes rewrites its config, so copy a writable file instead of linking the read-only store path.
  # `C` only copies when the file is missing: delete ~/.config/safeeyes/safeeyes.json to pick up edits here.
  systemd.tmpfiles.rules = [
    "d ${home}/.config/safeeyes 0755 ${user} users -"
    "C ${home}/.config/safeeyes/safeeyes.json 0644 ${user} users - ${./safeeyes.json}"
  ];
}
