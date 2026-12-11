# Asset pipeline CLIs for GLB/VRM work: mesh + texture compression, image conversion,
# Unity extraction. Gated on threeD.pipeline.enable (extras on threeD.pipeline.extras.enable).
#
# gltf-transform is npm-only (not in nixpkgs), so it is pinned as a mise conf.d fragment
# and installed by the mise-global-tools user unit from modules/dev/mise.nix.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.threeD;
  inherit (config.my) home;

  gltfTransformFragment = pkgs.writeText "3d.toml" ''
    [tools]
    "npm:@gltf-transform/cli" = "4.5.1"
  '';
in
{
  options.threeD.pipeline = {
    enable = lib.mkEnableOption "3D asset pipeline CLIs (gltfpack, ktx, gltf-transform, ImageMagick, OIIO)";
    extras.enable = lib.mkEnableOption "pipeline extras (AssetRipper, tev, assimp)";
  };

  config = lib.mkMerge [
    (lib.mkIf (cfg.enable && cfg.pipeline.enable) {
      environment.systemPackages = with pkgs; [
        meshoptimizer # gltfpack: meshopt/quantize/simplify GLBs, built with basisu + webp
        ktx-tools # ktx create/info/validate; gltf-transform's ktx2 commands shell out to it
        imagemagick # magick: resize, convert, channel-pack texture maps
        openimageio # oiiotool / iinfo / maketx: EXR and HDR conversion
      ];

      systemd.tmpfiles.rules = [
        "L+ ${home}/.config/mise/conf.d/3d.toml - - - - ${gltfTransformFragment}"
      ];
      # mise-global-tools re-runs on switch when this fragment changes.
      systemd.user.services.mise-global-tools.restartTriggers = [ gltfTransformFragment ];
    })

    (lib.mkIf (cfg.enable && cfg.pipeline.enable && cfg.pipeline.extras.enable) {
      environment.systemPackages = with pkgs; [
        assetripper # Unity bundle extractor (local web UI); cross-check for UnityPy output
        tev # HDR/EXR viewer with per-channel and exposure inspection
        assimp # assimp CLI: info / export across FBX, OBJ, glTF, ...
      ];
    })
  ];
}
