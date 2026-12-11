# Blender built with ROCm so Cycles can render on HIP.
#
# pkgsRocm.blender is on cache.nixos.org and ships a native gfx1031 Cycles kernel,
# so the 6700 XT needs no HSA_OVERRIDE_GFX_VERSION (unlike Ollama/rocBLAS).
# Native Wayland (GHOST_WAYLAND) is built in; WAYLAND_DISPLAY= blender forces XWayland.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.threeD;
  blender = pkgs.pkgsRocm.blender;

  withPython =
    if cfg.blender.pythonPackages blender.pythonPackages == [ ] then
      blender
    else
      blender.withPackages cfg.blender.pythonPackages;

in
{
  options.threeD.blender = {
    enable = lib.mkEnableOption "Blender with HIP (ROCm) Cycles" // {
      default = true;
    };

    pythonPackages = lib.mkOption {
      type = lib.types.functionTo (lib.types.listOf lib.types.package);
      default = _: [ ];
      example = lib.literalExpression "ps: [ ps.scipy ]";
      description = "Python modules for add-ons that import third-party packages (blender.withPackages).";
    };

    package = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      default = withPython;
      description = "The Blender that gets installed (HIP + Python modules); blender-sandbox runs it too.";
    };
  };

  config = lib.mkIf (cfg.enable && cfg.blender.enable) {
    environment.systemPackages = [ withPython ];
  };
}
