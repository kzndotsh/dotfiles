# Desktop sops-nix base. Each service declares its own `sops.secrets` / `sops.templates` next to its
# unit, so it only gets the keys it uses. Values are decrypted to /run/secrets (RAM) at activation.
{ config, inputs, lib, pkgs, identity, ... }:
let
  inherit (config.my) username;
  tunnelFields = [ "AccountTag" "TunnelID" "TunnelName" "TunnelSecret" ];
  tunnels = lib.attrNames identity.namedTunnels;
  # The setgid wrapper is the only `op` the 1Password app accepts for unlock prompts.
  adminKey = pkgs.writeShellScript "sops-admin-key" ''
    exec /run/wrappers/bin/op document get "sops admin age keys"
  '';
in
{
  imports = [ inputs.sops-nix.nixosModules.sops ];

  # Editing secrets: sops asks 1Password for the admin key each time, so it never sits on disk.
  environment.sessionVariables.SOPS_AGE_KEY_CMD = "${adminKey}";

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
