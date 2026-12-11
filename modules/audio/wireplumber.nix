_:
{
  # WirePlumber drop-ins live in /etc/wireplumber/wireplumber.conf.d/ — filenames sort alphanumerically.
  services.pipewire.wireplumber.extraConfig = {
    # Higher priority.session wins default sink/source. Keep sinks below ~1500 or their
    # monitor steals default-source; FiiO at 2000 is fine because Yeti input is 2500.
    "50-device-priority" = {
      "monitor.alsa.rules" = [
        {
          matches = [{ "node.name" = "~alsa_output.usb-FIIO*"; }];
          actions.update-props = {
            "priority.driver" = 2000;
            "priority.session" = 2000;
          };
        }
        {
          matches = [{ "node.name" = "~alsa_input.usb-Blue_Microphones*"; }];
          actions.update-props = {
            "priority.driver" = 2500;
            "priority.session" = 2500;
          };
        }
        {
          matches = [{ "node.name" = "~alsa_input.usb-EMEET*"; }];
          actions.update-props = {
            "priority.driver" = 1800;
            "priority.session" = 1800;
          };
        }
      ];
    };

    # FiiO E10: pro-audio locks 44.1 kHz — VC/Yeti run 48 kHz and resampling causes pops.
    "51-fiio-profile" = {
      "monitor.alsa.rules" = [
        {
          matches = [{ "device.name" = "~alsa_card.usb-FIIO*"; }];
          actions.update-props = {
            "device.profile" = "output:analog-stereo";
          };
        }
      ];
    };

    # Yeti X: skip WirePlumber's "best profile" — it often picks a multichannel/IEC958 mix we don't want.
    "52-yeti-profile" = {
      "monitor.alsa.rules" = [
        {
          matches = [{ "device.name" = "~alsa_card.usb-Blue_Microphones*"; }];
          actions.update-props = {
            "device.profile" = "input:analog-stereo";
          };
        }
      ];
    };

    # Mute onboard and HDMI audio (alsa_card.pci-*). This also silences GPU HDMI output.
    "53-disable-devices" = {
      "monitor.alsa.rules" = [
        {
          matches = [{ "device.name" = "~alsa_card.pci-*"; }];
          actions.update-props = {
            "device.disabled" = true;
          };
        }
      ];
    };

    # WirePlumber suspends idle USB nodes after 5s by default — that causes pops on wake.
    # Complements boot/udev.nix setting power/control=on for the FiiO and Yeti.
    "99-disable-suspend" = {
      "monitor.alsa.rules" = [
        {
          matches = [
            { "node.name" = "~alsa_output.usb-*"; }
            { "node.name" = "~alsa_input.usb-*"; }
          ];
          actions.update-props = {
            "session.suspend-timeout-seconds" = 0;
          };
        }
      ];
    };

    # Vesktop's venmic recreates these nodes per screenshare; a restored near-zero volume on
    # vencord-screen-share made stream audio silent, and venmic sets its own mute state anyway.
    "55-venmic-no-restore" = {
      "stream.rules" = [
        {
          matches = [{ "node.name" = "~vencord-*"; }];
          actions.update-props = {
            "state.restore-props" = false;
          };
        }
      ];
    };

    # Default capture volume when WirePlumber has no saved route. Linear: 0.22 is the 60% that
    # pavucontrol and `wpctl` show (0.6^3), about -13 dB, which measured well for fish-voice.
    # 0.8 linear would be about -2 dB, far louder. A saved route in
    # ~/.local/state/wireplumber/default-routes overrides this.
    "54-yeti-volume" = {
      "monitor.alsa.rules" = [
        {
          matches = [{ "device.name" = "~alsa_card.usb-Blue_Microphones*"; }];
          actions.update-props = {
            "device.routes.default-source-volume" = 0.22;
          };
        }
      ];
    };
  };
}
