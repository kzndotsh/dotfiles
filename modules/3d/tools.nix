# Companions for Blender work. Gated on threeD.tools.enable.
#
# f3d also installs a thumbnailer; modules/packages already links share/thumbnailers.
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
  options.threeD.tools.enable = lib.mkEnableOption "3D companions (f3d, MeshLab, Material Maker)";

  config = lib.mkIf (cfg.enable && cfg.tools.enable) {
    environment.systemPackages = with pkgs; [
      f3d # fast glTF/FBX/OBJ/STL/USD viewer
      meshlab # mesh inspection, cleanup, decimation
      material-maker # node-based procedural PBR textures
    ];
  };
}
