{
  description = "dotfiles";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    wrappers = {
      url = "github:hermetic-foundation/nix-wrappers";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Fish Audio proxy (nixosModules.proxy → services.fish-audio-suite-proxy).
    fish-audio-suite = {
      url = "github:kzndotsh/fish-audio-suite";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    NixVirt = {
      url = "https://flakehub.com/f/AshleyYakeley/NixVirt/*.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    terranix = {
      url = "github:terranix/terranix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    kiro-gateway = {
      url = "github:jwadow/kiro-gateway";
      flake = false;
    };

    nix-gaming = {
      url = "github:fufexan/nix-gaming";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    findDupeTracks = {
      url = "github:veryboringhwl/spicetify-extensions";
      flake = false;
    };

    cratedigger = {
      url = "github:kzndotsh/spicetify-cratedigger";
      flake = false;
    };

    cratesorter = {
      url = "github:kzndotsh/spicetify-cratesorter";
      flake = false;
    };

    grok-bot = {
      url = "github:jordangarrison/grok-bot-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    llmcord = {
      url = "github:jakobdylanc/llmcord";
      flake = false;
    };

    nix-topology = {
      url = "github:oddlama/nix-topology";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # claude-desktop (official Linux .deb repack); no follows — keeps numtide cache hits
    llm-agents.url = "github:numtide/llm-agents.nix";
  };

  outputs =
    { self, nixpkgs, ... }@inputs:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };

      identity = import ./lib/identity.nix;
      specialArgs = { inherit inputs self identity; };

      vpsId = identity // {
        hostName = identity.vpsHostName;
        sopsFile = ./secrets/vps.yaml;
      };

      mkVps = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs self; identity = vpsId; };
        modules = [
          ./modules/identity.nix
          ./hosts/vps/configuration.nix
          inputs.disko.nixosModules.disko
          inputs.sops-nix.nixosModules.sops
          inputs.nix-topology.nixosModules.default
          "${nixpkgs}/nixos/modules/misc/nixpkgs/read-only.nix"
          { nixpkgs.pkgs = pkgs; }
        ];
      };

      tf = inputs.terranix.lib.terranixConfiguration {
        inherit system;
        modules = [ ./infra ];
        extraArgs = { identity = vpsId; };
      };

      # Tokens for OpenTofu, decrypted into this process only (needs the admin age key).
      sourceEnv = ''
        PLAIN_ENV="$(${pkgs.sops}/bin/sops --decrypt "$ROOT/secrets/infra.env")"
        set -a
        # shellcheck disable=SC1090
        source <(printf '%s\n' "$PLAIN_ENV")
        set +a
        unset PLAIN_ENV
      '';

      requireHetznerCloudflare = ''
        : "''${HCLOUD_TOKEN:?missing HCLOUD_TOKEN — set it with: sops secrets/infra.env}"
        : "''${CLOUDFLARE_API_TOKEN:?missing CLOUDFLARE_API_TOKEN}"
        : "''${TF_VAR_cloudflare_zone_id:?missing TF_VAR_cloudflare_zone_id}"
        : "''${TF_VAR_cloudflare_account_id:?missing TF_VAR_cloudflare_account_id — Cloudflare account ID (Zero Trust)}"
        : "''${TF_VAR_crew_access_emails:?missing TF_VAR_crew_access_emails — JSON list of emails allowed through Cloudflare Access}"
      '';

      tofuPrep = ''
        ROOT="$(git rev-parse --show-toplevel)"
        WORK="$ROOT/infra/state/kzn"
        mkdir -p "$WORK"
        cd "$WORK"
        ${sourceEnv}
        ${requireHetznerCloudflare}
        rm -f config.tf.json
        cp "${tf}" config.tf.json
        ${pkgs.opentofu}/bin/tofu init -input=false
      '';

      mkTofuApp = name: command: {
        type = "app";
        program = toString (pkgs.writers.writeBash name ''
          set -euo pipefail
          ${tofuPrep}
          ${pkgs.opentofu}/bin/tofu ${command} "$@"
        '');
        meta.description = "OpenTofu ${command} for the kzn VPS (infra/state/kzn)";
      };

      # Crew tunnel only: -target keeps tofu away from the VPS, firewall and other DNS records.
      crewTargets = nixpkgs.lib.concatMapStringsSep " " (t: "-target=${t}") [
        "random_bytes.crew"
        "cloudflare_zero_trust_tunnel_cloudflared.crew"
        "cloudflare_dns_record.crew"
        "cloudflare_zero_trust_access_identity_provider.onetimepin"
        "cloudflare_zero_trust_access_policy.crew"
        "cloudflare_zero_trust_access_application.crew"
        "cloudflare_ruleset.no_rum_protected"
      ];

      mkCrewApp = name: command: {
        type = "app";
        program = toString (pkgs.writers.writeBash name ''
          set -euo pipefail
          ${tofuPrep}
          ${pkgs.opentofu}/bin/tofu ${command} ${crewTargets} "$@"
        '');
        meta.description = "OpenTofu ${command} for the crew.kzn.sh tunnel + Access only (-target)";
      };

      desktop = nixpkgs.lib.nixosSystem {
        inherit specialArgs;
        modules = [
          ./modules/identity.nix
          ./hosts/desktop/configuration.nix
          inputs.wrappers.nixosModules.system-wrappers
          inputs.NixVirt.nixosModules.default
          inputs.spicetify-nix.nixosModules.spicetify
          inputs.nix-topology.nixosModules.default
          inputs.fish-audio-suite.nixosModules.proxy
          "${nixpkgs}/nixos/modules/misc/nixpkgs/read-only.nix"
          { nixpkgs.pkgs = pkgs; }
        ];
      };

      hardenedVm = nixpkgs.lib.nixosSystem {
        inherit specialArgs;
        modules = [
          ./modules/identity.nix
          ./hosts/hardened-vm/configuration.nix
          inputs.disko.nixosModules.disko
          inputs.nix-topology.nixosModules.default
          "${nixpkgs}/nixos/modules/misc/nixpkgs/read-only.nix"
          { nixpkgs.pkgs = pkgs; }
        ];
      };

      # Topology stub — Windows guest; not deployed via nixos-anywhere.
      windowsVm = nixpkgs.lib.nixosSystem {
        inherit specialArgs;
        modules = [
          ./hosts/windows-vm/configuration.nix
          inputs.nix-topology.nixosModules.default
          "${nixpkgs}/nixos/modules/misc/nixpkgs/read-only.nix"
          { nixpkgs.pkgs = pkgs; }
        ];
      };

      topologyPkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        overlays = [ inputs.nix-topology.overlays.default ];
      };
    in
    {
      packages.${system} = {
        kiro-gateway = import ./packages/kiro-gateway {
          inherit (pkgs) lib python3 runCommand writeShellApplication;
          kiroGatewaySrc = inputs.kiro-gateway;
        };
        kirocrew = pkgs.callPackage ./packages/kirocrew { };
        crankshaft = pkgs.callPackage ./packages/crankshaft { };
        session-desktop = pkgs.callPackage ./packages/session-desktop { };
        wl-video-idle-inhibit = pkgs.callPackage ./packages/wl-video-idle-inhibit { };
        xembedsniproxy = pkgs.callPackage ./packages/xembedsniproxy { };
      };

      nixosConfigurations = {
        ${identity.hostName} = desktop;
        hardened-vm = hardenedVm;
        windows-vm = windowsVm;
        vps = mkVps;
      };

      topology.${system} = import inputs.nix-topology {
        pkgs = topologyPkgs;
        modules = [
          ./topology.nix
          { inherit (self) nixosConfigurations; }
        ];
      };

      apps.${system} = {
        vm-install = {
          type = "app";
          program = toString (pkgs.writeShellScript "vm-install" ''
            set -e

            IMG="/var/lib/libvirt/images/hardened-vm/hardened-vm.qcow2"

            echo "Building hardened-vm disk image with LUKS..."
            echo "Enter LUKS password for the VM:"
            read -s LUKS_PASS
            echo "$LUKS_PASS" > /tmp/luks-password

            nix build .#nixosConfigurations.hardened-vm.config.system.build.diskoImages \
              --out-link /tmp/hardened-vm-build

            echo "Installing image into libvirt pool..."
            sudo mkdir -p /var/lib/libvirt/images/hardened-vm
            sudo cp --reflink=auto /tmp/hardened-vm-build/main.raw "$IMG.raw"
            sudo ${pkgs.qemu}/bin/qemu-img convert \
              -f raw -O qcow2 \
              -o cluster_size=2M,preallocation=metadata,lazy_refcounts=on \
              "$IMG.raw" "$IMG"
            sudo rm -f "$IMG.raw"
            rm -f /tmp/luks-password /tmp/hardened-vm-build

            echo "Done. Start the VM from virt-manager."
            echo "LUKS passphrase will be required at boot."
          '');
          meta.description = "Build the hardened-vm disko image and install it into libvirt";
        };

        windows-vm-install = {
          type = "app";
          program = toString (pkgs.writeShellScript "windows-vm-install" ''
            set -euo pipefail
            POOL="/var/lib/libvirt/images/windows-vm"
            IMG="$POOL/windows-vm.qcow2"
            ISO_DST="$POOL/installer.iso"
            ISO_SRC="''${1:-}"

            sudo mkdir -p "$POOL"
            if [[ ! -f "$IMG" ]]; then
              echo "Creating 128G qcow2 at $IMG ..."
              sudo ${pkgs.qemu}/bin/qemu-img create -f qcow2 \
                -o cluster_size=2M,preallocation=metadata,lazy_refcounts=on \
                "$IMG" 128G
            else
              echo "Disk already exists: $IMG"
            fi

            if [[ -n "$ISO_SRC" ]]; then
              [[ -f "$ISO_SRC" ]] || { echo "ISO not found: $ISO_SRC" >&2; exit 1; }
              echo "Staging Windows ISO -> $ISO_DST"
              sudo cp --reflink=auto "$ISO_SRC" "$ISO_DST"
            elif [[ ! -f "$ISO_DST" ]]; then
              echo "No ISO given. Attach a Windows 11 x64 ISO in virt-manager (CD) for first boot."
            fi

            echo "Start domain windows-vm from virt-manager."
            echo "If the installer sees no disk, load viostor (not vioscsi) from the virtio-win CD."
            echo "After install, eject the Windows ISO so libvirt does not depend on $ISO_DST."
          '');
          meta.description = "Create the windows-vm qcow2 disk and optionally stage a Windows ISO";
        };

        desktop-install = {
          type = "app";
          program = nixpkgs.lib.getExe (import ./hosts/desktop/install.nix { inherit pkgs self identity; });
          meta.description = "Wipe the Samsung 970 and install ikigai (run from a NixOS USB stick)";
        };

        vps-plan = mkTofuApp "vps-plan" "plan";
        vps-apply = mkTofuApp "vps-apply" "apply";
        vps-destroy = mkTofuApp "vps-destroy" "destroy";
        crew-plan = mkCrewApp "crew-plan" "plan";
        crew-apply = mkCrewApp "crew-apply" "apply";

        vps-install = {
          type = "app";
          program = toString (pkgs.writeShellScript "vps-install" ''
            set -euo pipefail
            ROOT="$(git rev-parse --show-toplevel)"
            HOST="''${1:-root@${identity.ipv4}}"
            cd "$ROOT"

            echo "Enter LUKS password for the kzn VPS:"
            read -s LUKS_PASS

            TMPDIR=$(mktemp -d)
            echo "$LUKS_PASS" > "$TMPDIR/luks-password"

            # Both keys live in secrets/operator.yaml, which only the admin key opens.
            operator() { ${pkgs.sops}/bin/sops --decrypt --extract "[\"$1\"]" secrets/operator.yaml; }
            mkdir -p "$TMPDIR/etc/ssh" "$TMPDIR/var/lib/sops-nix"
            operator vps-initrd-host-key > "$TMPDIR/etc/ssh/ssh_host_ed25519_key"
            operator vps-age.key > "$TMPDIR/var/lib/sops-nix/key.txt"
            chmod 600 "$TMPDIR/etc/ssh/ssh_host_ed25519_key" "$TMPDIR/var/lib/sops-nix/key.txt"

            echo "Installing NixOS on $HOST via nixos-anywhere (wipes the disk, flake path:$ROOT#vps)..."
            nix run github:nix-community/nixos-anywhere -- \
              --flake "path:$ROOT#vps" \
              --disk-encryption-keys /tmp/luks-password "$TMPDIR/luks-password" \
              --extra-files "$TMPDIR" \
              "$HOST"

            rm -rf "$TMPDIR"
          '');
          meta.description = "Install NixOS on the kzn VPS with nixos-anywhere";
        };

        vps-switch = {
          type = "app";
          program = toString (pkgs.writeShellScript "vps-switch" ''
            set -euo pipefail
            ROOT="$(git rev-parse --show-toplevel)"
            HOST="''${1:-root@${identity.ipv4}}"
            echo "Switching kzn VPS..."
            nixos-rebuild switch --flake "path:$ROOT#vps" --target-host "$HOST" --use-remote-sudo
          '');
          meta.description = "Remote nixos-rebuild switch for the kzn VPS";
        };

        vps-tunnels-sync = {
          type = "app";
          program = toString (pkgs.writers.writeBash "vps-tunnels-sync" ''
            set -euo pipefail
            ROOT="$(git rev-parse --show-toplevel)"
            WORK="$ROOT/infra/state/kzn"
            SOPS_OUT="$ROOT/secrets/cloudflared.yaml"

            mkdir -p "$WORK"
            cd "$WORK"
            ${sourceEnv}
            ${requireHetznerCloudflare}

            rm -f config.tf.json
            cp "${tf}" config.tf.json
            ${pkgs.opentofu}/bin/tofu init -input=false

            PLAIN="$(mktemp)"
            trap 'rm -f "$PLAIN"' EXIT
            ALL="$(${pkgs.opentofu}/bin/tofu output -json)"
            ${pkgs.jq}/bin/jq --argjson n '${builtins.toJSON (builtins.attrNames identity.namedTunnels)}' \
              'with_entries(select(.key | IN($n[]))) | map_values(.value)' <<<"$ALL" > "$PLAIN"

            ${pkgs.sops}/bin/sops --encrypt --input-type json --output-type yaml \
              --filename-override "$SOPS_OUT" "$PLAIN" > "$SOPS_OUT"

            echo "Wrote $SOPS_OUT. Commit it, then: nh os switch ~/dotfiles"
            echo "Then restart: systemctl --user restart ${nixpkgs.lib.concatMapStringsSep " " (n: "cloudflared-${n}") (builtins.attrNames identity.namedTunnels)}"
          '');
          meta.description = "Sync Cloudflare tunnel credentials from tofu output into sops";
        };

        topology-render = {
          type = "app";
          program = toString (pkgs.writeShellScript "topology-render" ''
            set -euo pipefail
            ROOT="$(git rev-parse --show-toplevel)"
            OUT="/tmp/nix-topology-out"
            nix build "$ROOT#topology.x86_64-linux.config.output" --out-link "$OUT"
            echo "main.svg   -> $OUT/main.svg"
            echo "network.svg -> $OUT/network.svg"
            if command -v xdg-open >/dev/null; then
              xdg-open "$OUT/main.svg" >/dev/null 2>&1 || true
            fi
          '');
          meta.description = "Build nix-topology SVGs and open main.svg";
        };
      };

      formatter.${system} = pkgs.nixfmt;
    };
}
