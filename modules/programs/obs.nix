# OBS Studio with plugins (wrapOBS) and a v4l2loopback virtual camera.
{ config, pkgs, ... }:
let
  obsRoot = "${config.users.users.${config.my.username}.home}/.config/obs-studio";
  obsDir = "${obsRoot}/basic";

  # Seed for the "Camera" profile + scene collection: EMEET webcam → virtual cam.
  # OBS rewrites these at runtime, so tmpfiles copies them only when missing.
  # V4L2 packing (linux-v4l2): fourcc as int, resolution (w<<16)|h, frame interval (num<<16)|den.
  cameraProfile = pkgs.writeText "obs-camera-basic.ini" ''
    [General]
    Name=Camera

    [Video]
    BaseCX=1920
    BaseCY=1080
    OutputCX=1920
    OutputCY=1080
    FPSType=0
    FPSCommon=30
    ScaleType=bicubic
    ColorFormat=NV12
    ColorSpace=709
    ColorRange=Partial
  '';
  cameraCollection = pkgs.writeText "obs-camera-collection.json" (builtins.toJSON {
    name = "Camera";
    current_scene = "Camera";
    current_program_scene = "Camera";
    scene_order = [ { name = "Camera"; } ];
    sources = [
      {
        name = "Webcam";
        id = "v4l2_input";
        versioned_id = "v4l2_input";
        settings = {
          device_id = "/dev/video0";
          pixelformat = 1196444237; # MJPG
          resolution = 1920 * 65536 + 1080;
          framerate = 1 * 65536 + 30; # 1/30 s
          buffering = true;
        };
        # Neutral values; tune brightness/gamma in OBS.
        filters = [
          {
            name = "Color Correction";
            id = "color_filter_v2";
            versioned_id = "color_filter_v2";
            settings = { };
          }
        ];
      }
      {
        name = "Camera";
        id = "scene";
        versioned_id = "scene";
        settings = {
          id_counter = 1;
          items = [
            {
              name = "Webcam";
              id = 1;
              visible = true;
              pos = { x = 0.0; y = 0.0; };
              scale = { x = 1.0; y = 1.0; };
            }
          ];
        };
      }
    ];
  });

  obsCamera = pkgs.writeShellApplication {
    name = "obs-camera";
    runtimeInputs = [ config.programs.obs-studio.finalPackage ];
    text = ''exec obs --profile Camera --collection Camera --startvirtualcam "$@"'';
  };
  obsCameraDesktop = pkgs.makeDesktopItem {
    name = "obs-camera";
    desktopName = "OBS Camera";
    comment = "OBS with the Camera profile and virtual camera on";
    exec = "${obsCamera}/bin/obs-camera";
    icon = "com.obsproject.Studio";
    categories = [ "AudioVideo" "Recorder" ];
  };

  # Websocket URL (obsws://localhost:4455/<password>) stays out of the store.
  obsReplaySave = pkgs.writeShellApplication {
    name = "obs-replay-save";
    runtimeInputs = [ pkgs.obs-cmd pkgs.libnotify ];
    text = ''
      OBS_WEBSOCKET_URL="$(cat "$HOME/.secrets/obs-websocket.url")"
      export OBS_WEBSOCKET_URL
      if obs-cmd replay save; then
        notify-send -a OBS "Replay saved"
      else
        notify-send -a OBS -u critical "Replay save failed"
      fi
    '';
  };
in
{
  programs.obs-studio = {
    enable = true;
    plugins = with pkgs.obs-studio-plugins; [
      obs-pipewire-audio-capture
      obs-vkcapture
      obs-vaapi
      wlrobs
    ];
  };

  # Not enableVirtualCamera: it hardcodes video_nr=1, which the webcam already owns.
  boot = {
    kernelModules = [ "v4l2loopback" ];
    # 0.15.4's `make install` runs depmod; its modules.* indexes collide with the kernel's in buildEnv.
    extraModulePackages = [
      (config.boot.kernelPackages.v4l2loopback.overrideAttrs (old: {
        postInstall = (old.postInstall or "") + ''
          rm -f $out/lib/modules/*/modules.*
        '';
      }))
    ];
    extraModprobeConfig = ''
      options v4l2loopback devices=1 video_nr=10 card_label="OBS Cam" exclusive_caps=1
    '';
  };

  environment.systemPackages = [
    pkgs.obs-cmd
    obsReplaySave
    obsCamera
    obsCameraDesktop
  ];

  # C copies store files read-only and root-owned; z hands them to the user as 0644.
  systemd.tmpfiles.rules =
    let
      owner = "${config.my.username} users";
    in
    [
      # Parents too: tmpfiles would otherwise create missing ones root-owned.
      "d ${obsRoot} 0755 ${owner} -"
      "d ${obsDir} 0755 ${owner} -"
      "d ${obsDir}/profiles 0755 ${owner} -"
      "d ${obsDir}/profiles/Camera 0755 ${owner} -"
      "C ${obsDir}/profiles/Camera/basic.ini - - - - ${cameraProfile}"
      "z ${obsDir}/profiles/Camera/basic.ini 0644 ${owner} -"
      "d ${obsDir}/scenes 0755 ${owner} -"
      "C ${obsDir}/scenes/Camera.json - - - - ${cameraCollection}"
      "z ${obsDir}/scenes/Camera.json 0644 ${owner} -"
    ];
}
