{
  callPackage,
  lib,
  core,
  emulation,
  flake,
  packages,
  platform,
}:
let
  inherit (builtins) functionArgs intersectAttrs;
  forwarded_port = "2222";
  hardware_address = "52:54:00:12:34:56";
  step =
    directory:
    callPackage directory (
      intersectAttrs (functionArgs (import directory)) {
        inherit
          core
          emulation
          packages
          platform
          flake
          forwarded_port
          hardware_address
          ;
      }
    );
  steps = [
    (step ./steps/boot)
    (step ./steps/network_wake)
    (step ./steps/preferences)
    (step ./steps/environment)
    (step ./steps/session)
    (step ./steps/seat)
    (step ./steps/desktop)
    (step ./steps/remote_stream)
    (step ./steps/transition)
    (step ./steps/consumer)
  ];
in
emulation.walk {
  name = "software";
  report_tag = "software";
  transition_program = "${platform.packages.cymenixos}/bin/cymenixos";
  inherit steps;
  memory = "2048";
  display_arguments = lib.concatStringsSep " " [
    "-vga none -device virtio-vga"
    "-netdev user,id=network,hostfwd=tcp:127.0.0.1:${forwarded_port}-:22"
    "-device e1000,netdev=network,mac=${hardware_address}"
  ];
}
