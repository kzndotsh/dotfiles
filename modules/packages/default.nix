{ inputs, pkgs, ... }:
let
  # fastmcp marks itself broken on mcp >= 2; build mcp-nixos against the mcp 1.x line.
  mcpNixos = pkgs.mcp-nixos.override {
    python3Packages =
      (pkgs.python3.override {
        packageOverrides = pyFinal: _: { mcp = pyFinal.mcp_1; };
      }).pkgs;
  };

  # Electron can't detect a keyring backend under Sway (XDG_CURRENT_DESKTOP=sway) and falls back to "no keyring".
  claudeDesktop = pkgs.symlinkJoin {
    name = "claude-desktop";
    paths = [ inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-desktop ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/claude-desktop --add-flags "--password-store=gnome-libsecret"
    '';
  };

  # Second account: own Electron profile (separate login + single-instance lock) and the same
  # Claude Code config dir as the `claude2` alias (modules/shell/zsh.nix).
  claudeDesktop2 = pkgs.symlinkJoin {
    name = "claude-desktop2";
    paths = [
      (pkgs.writeShellScriptBin "claude-desktop2" ''
        export CLAUDE_CONFIG_DIR="$HOME/.claude-2"
        exec ${claudeDesktop}/bin/claude-desktop --user-data-dir="$HOME/.config/Claude-2" "$@"
      '')
      (pkgs.makeDesktopItem {
        name = "claude-desktop2";
        desktopName = "Claude (2)";
        genericName = "AI Assistant";
        exec = "claude-desktop2 %U";
        icon = "claude-desktop";
        categories = [ "Utility" "Development" ];
        startupWMClass = "com.anthropic.Claude";
      })
      # claude:// (sign-in callback) goes to whichever profile is running; both → fuzzel picks.
      (pkgs.writeShellScriptBin "claude-url-handler" ''
        # Chromium passes --user-data-dir to every child; SingletonLock pids are FHS-namespaced.
        running() { pgrep -f -- "--user-data-dir=$HOME/\.config/$1( |$)" >/dev/null; }
        target=claude-desktop
        if running Claude-2; then
          if ! running Claude; then
            target=claude-desktop2
          else
            pick=$(printf 'Claude\nClaude (2)\n' | fuzzel --dmenu --prompt 'Sign in to: ') || exit 0
            [ "$pick" = "Claude (2)" ] && target=claude-desktop2
          fi
        fi
        if [ "$target" = claude-desktop2 ]; then
          exec claude-desktop2 "$@"
        fi
        exec ${claudeDesktop}/bin/claude-desktop "$@"
      '')
      (pkgs.makeDesktopItem {
        name = "claude-url-handler";
        desktopName = "Claude URL handler";
        exec = "claude-url-handler %u";
        noDisplay = true;
        mimeTypes = [ "x-scheme-handler/claude" ];
      })
    ];
  };

  # nixpkgs sets AWS_LC_SYS_USE_SYSTEM=1, so Rust apps that only ship openssl fail in aws-lc-sys.
  withAwsLc = p: p.overrideAttrs (old: { buildInputs = old.buildInputs ++ [ pkgs.aws-lc ]; });

in
{
  environment.systemPackages = with pkgs; [
    sops
    weechat
    mcpNixos
    kiro
    kiro-cli
    pwvucontrol
    ffmpegthumbnailer
    shared-mime-info
    gdk-pixbuf
    webp-pixbuf-loader
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
    gst_all_1.gst-plugins-bad
    gst_all_1.gst-plugins-ugly
    gst_all_1.gst-libav
    teams-for-linux
    signal-desktop
    (gajim.overrideAttrs (old: {
      nativeBuildInputs = old.nativeBuildInputs ++ [
        python3Packages.setuptools
      ];
      propagatedBuildInputs = old.propagatedBuildInputs ++ [
        python3Packages.gpgme
      ];
    }))
    halloy
    (withAwsLc newsflash)
    nicotine-plus
    seahorse
    kdePackages.kleopatra # GUI for PGP keys, encrypting and decrypting
    (withAwsLc tsukimi)
    opencode
    just
    dbeaver-bin # SQL client (MySQL / Postgres / SQLite)
    element-desktop
    telegram-desktop
    zoom-us
    cheese
    # Webcam UVC controls / preview (EMEET Nova 4K, etc.).
    v4l-utils
    cameractrls
    (cameractrls.override { withGtk = 4; })
    guvcview
    libreoffice-stable
    obsidian
    pandoc
    typst
    inter
    hunspell
    hunspellDicts.en_US
    tree
    libva-utils
    ffmpeg
    czkawka-full
    fsearch
    yt-dlp
    man-pages
    man-pages-posix
    libheif
    nix-tree
    nixd
    statix
    deadnix
    nvd
    nix-output-monitor
    # Formatters / linters
    nixfmt            # Nix (RFC-166 official formatter)
    ruff              # Python linter + formatter
    shellcheck        # shell script linter
    shfmt             # shell formatter
    taplo             # TOML formatter
    yamllint          # YAML linter
    markdownlint-cli2 # Markdown linter
    mdformat          # Markdown formatter (CommonMark)
    prettier          # JS / TS / JSON / CSS / HTML / MD
    typos             # source-code spell checker
    wakatime-cli      # coding time tracker CLI (editor plugins call it); nixpkgs tracks latest
    inxi
    fastfetch
    ripgrep
    fd
    fzf
    jq
    bc
    bat
    comma
    glow
    (python3.withPackages (ps: [ ps.python-gnupg ]))
    gnupg
    openssl
    libnotify
    magic-wormhole
    copyparty
    cloudflared
    curl-impersonate    # browser TLS/JA3 fingerprint impersonation — curl_firefox147, curl_chrome150, etc.
    wrangler            # CF Workers CLI — deploy/dev without full tofu flow
    opentofu            # tofu CLI directly (also available via nix run .#vps-*)
    cloudflare-warp     # warp-cli (daemon needs services.cloudflare-warp NixOS module)
    session-desktop
    simplex-chat-desktop
    vesktop
    mumble
    gcc
    code-cursor
    inputs.grok-bot.packages.${pkgs.stdenv.hostPlatform.system}.default
    claudeDesktop
    claudeDesktop2
    duf
    ncdu
    testdisk            # photorec (deleted-file recovery) + testdisk (partition repair)
    tokei
    tealdeer
    dog
    gping
    hyperfine
    alsa-utils
    wget
    curl
    rsync
    file
    nvtop
    pciutils
    usbutils
    killall
    xclip
    docker-compose
    (chromium.override {
      # Web Bluetooth on Linux (FFE0 UART modules, etc.).
      commandLineArgs = [
        "--enable-features=WebBluetooth,WebBluetoothNewPermissionsBackend"
      ];
    })
    tor-browser
    ethtool
    xdg-ninja
    antigravity-ide
    antigravity-cli
    # Archive and compression tools for file-roller and CLI use.
    gnutar
    gzip
    bzip2
    xz
    zstd
    zip
    unzip
    p7zip
    unar
    unrar
    file-roller
    nautilus
    signal-export
    signal-cli
  ];

  environment.pathsToLink = [ "share/thumbnailers" ];
}
