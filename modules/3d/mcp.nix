# Blender Lab's official MCP server (threeD.blender.mcp), v1.0.3 from projects.blender.org.
#
# The add-on runs whatever Python the model sends with Blender's rights; its "weak
# sandbox" only blocks sys.exit. So the add-on is only loaded by blender-sandbox
# (sandbox.nix), never by plain `blender`, and enabling this turns the sandbox on.
# Not registered with Claude Code here: run `claude mcp add` yourself (see AGENTS.md).
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.threeD;
in
{
  options.threeD.blender.mcp.enable =
    lib.mkEnableOption "Blender MCP server (blender-mcp) + add-on in blender-sandbox";

  config = lib.mkIf (cfg.enable && cfg.blender.enable && cfg.blender.mcp.enable) {
    threeD.blender.sandbox.enable = true;
    environment.systemPackages = [ (pkgs.callPackage ../../packages/blender-mcp { }) ];
  };
}
