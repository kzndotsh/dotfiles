# Flat nixpkgs list for lab.enable — edit this file to add or drop tools.
{ config, lib, pkgs, ... }:
let
  cfg = config.lab;
in
{
  config = lib.mkIf cfg.enable {
    environment.systemPackages = with pkgs; [
      # wordlists
      seclists

      # osint
      # bbot 3.0.2 pins puremagic<2; nixpkgs ships 2.x
      (bbot.overridePythonAttrs (old: {
        pythonRelaxDeps = (old.pythonRelaxDeps or [ ]) ++ [ "puremagic" ];
      }))
      sn0int
      amass
      subfinder
      theharvester
      sherlock
      h8mail
      asn

      # web
      burpsuite
      # test_emudhra rejects its fixture CA against the current openssl; the rest pass
      (mitmproxy.overridePythonAttrs (old: {
        disabledTests = (old.disabledTests or [ ]) ++ [ "test_emudhra" ];
      }))
      ffuf
      feroxbuster
      nuclei
      nuclei-templates
      gobuster
      sqlmap
      nikto
      testssl

      # network
      nmap
      masscan
      tcpdump
      netcat
      socat
      proxychains-ng
      chisel
      sshuttle

      # active directory
      # netexec pins python312; anyio 4.14.2 TLS tests fail there — skip checks for netexec's closure only
      (pkgs.extend (_: prev: {
        pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
          (_: pyprev: lib.optionalAttrs (pyprev.python.pythonVersion == "3.12") {
            anyio = pyprev.anyio.overridePythonAttrs { doCheck = false; };
          })
        ];
      })).netexec
      responder
      enum4linux-ng
      evil-winrm
      bloodhound-py

      # passwords
      hashcat
      hashcat-utils
      john
      thc-hydra

      # binary / reversing
      gdb
      gef
      pwntools
      radare2
      ghidra
      jadx # APK -> Java/Kotlin (Android)
      ilspycmd # .NET / Unity C# DLL decompiler (Windows managed)
      apktool # APK manifest + resource decode (REA decode-android-resources)
      llvm # llvm-objdump / llvm-nm for Mach-O (macOS)
      binwalk # firmware carving (REA firmware route)
      unblob # firmware extraction (REA firmware route)

      # REA (reverse-engineer-anything) ships via npm, not nixpkgs. The wrapper pins a
      # REA-compatible node (>=24.22.1) directly, so it works from any shell (bash/zsh,
      # interactive or `-c`) without depending on mise activation reaching that shell.
      # GHIDRA_INSTALL_DIR below lets REA's Ghidra provider decompile.
      (writeShellScriptBin "rea" ''
        export PATH="${nodejs_24}/bin:$PATH"
        exec ${nodejs_24}/bin/npx -y rea-agents@6.9.0 "$@"
      '')

      # wireless / mitm on lan
      aircrack-ng
      bettercap

      # exploitation / misc
      metasploit
      exploitdb
    ];

    environment.sessionVariables = {
      NUCLEI_TEMPLATES = "${pkgs.nuclei-templates}/share/nuclei-templates";
      # REA (reverse-engineer-anything) needs this to find Ghidra for decompilation.
      GHIDRA_INSTALL_DIR = "${pkgs.ghidra}/lib/ghidra";
    };
  };
}
