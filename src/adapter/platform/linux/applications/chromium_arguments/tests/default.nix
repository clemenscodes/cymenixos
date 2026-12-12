{ platform, packages }:
let
  chromium_arguments = platform.applications.chromium_arguments {
    inherit packages;
  };
  desktop = display_protocol: { inherit display_protocol; };
  wayland_desktop = desktop "wayland";
in
[
  {
    name = "a program on Wayland runs on its platform of Ozone with decorations";
    outcome = chromium_arguments { desktop = wayland_desktop; };
    expectation = [
      "--ozone-platform=wayland"
      "--enable-wayland-ime"
      "--enable-features=WaylandWindowDecorations"
    ];
  }
  {
    name = "a program on X11 runs on the platform x11 of Ozone";
    outcome = chromium_arguments { desktop = desktop "x11"; };
    expectation = [ "--ozone-platform=x11" ];
  }
  {
    name = "a program without a desktop receives no argument of a display";
    outcome = chromium_arguments { desktop = null; };
    expectation = [ ];
  }
  {
    name = "the features of a program join those of its display in one switch";
    outcome = chromium_arguments {
      desktop = wayland_desktop;
      arguments = [ "--password-store=gnome-libsecret" ];
      activations = [
        "WebRTCPipeWireCapturer"
        "WaylandWindowDecorations"
      ];
      deactivations = [ "OutdatedBuildDetector" ];
    };
    expectation = [
      "--password-store=gnome-libsecret"
      "--ozone-platform=wayland"
      "--enable-wayland-ime"
      "--enable-features=WebRTCPipeWireCapturer,WaylandWindowDecorations"
      "--disable-features=OutdatedBuildDetector"
    ];
  }
  {
    name = "a feature of the display that the program turns off stays off";
    outcome = chromium_arguments {
      desktop = wayland_desktop;
      deactivations = [ "WaylandWindowDecorations" ];
    };
    expectation = [
      "--ozone-platform=wayland"
      "--enable-wayland-ime"
      "--disable-features=WaylandWindowDecorations"
    ];
  }
]
