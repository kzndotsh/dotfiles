# 3D stack — Blender with HIP (Cycles on the RX 6700 XT) plus mesh/texture companions.
#
# Submodules: blender tools pipeline
{ lib, ... }:
{
  imports = [
    ./blender.nix
    ./tools.nix
    ./pipeline.nix
  ];

  options.threeD.enable = lib.mkEnableOption "3D stack (Blender, mesh and texture tools, asset pipeline)";
}
