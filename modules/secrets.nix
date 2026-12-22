# Desktop sops-nix base. Each service declares its own `sops.secrets` / `sops.templates` next to its
# unit, so it only gets the keys it uses. Values are decrypted to /run/secrets (RAM) at activation.
{ config, inputs, lib, identity, ... }:
let
  inherit (config.my) username;
  tunnelFields = [ "AccountTag" "TunnelID" "TunnelName" "TunnelSecret" ];
  tunnels = lib.attrNames identity.namedTunnels;
in
{
  imports = [ inputs.sops-nix.nixosModules.sops ];

  sops = {
    defaultSopsFile = ../secrets/desktop.yaml;
    age = {
      keyFile = "/var/lib/sops-nix/key.txt";
      sshKeyPaths = [ ];
    };
    gnupg.sshKeyPaths = [ ];

    secrets = lib.listToAttrs (lib.concatMap (t: map (f: lib.nameValuePair "cloudflared/${t}/${f}" {
      sopsFile = ../secrets/cloudflared.yaml;
      key = "${t}/${f}";
    }) tunnelFields) tunnels);

    # cloudflared wants one JSON file per tunnel. The tunnel units run as the desktop user.
    templates = lib.listToAttrs (map (t: lib.nameValuePair "cloudflared-${t}.json" {
      owner = username;
      content = builtins.toJSON (lib.genAttrs tunnelFields (f: config.sops.placeholder."cloudflared/${t}/${f}"));
    }) tunnels);
  };
}
