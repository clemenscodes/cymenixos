{ cymenixos, ... }:
let
  inherit (cymenixos.packages)
    coreutils
    linuxPackages
    openrazer-daemon
    polychromatic
    runCommand
    util-linux
    ;
  inherit (cymenixos)
    adapter
    contribution
    ports
    ;
  group_name = "pointer_configuration";
  driver_source = linuxPackages.openrazer.src;
  pointer_rules = runCommand "openrazer-rules" { } ''
    mount_program="$out/bin/razer_mount"
    rules_file="$out/lib/udev/rules.d/99-razer.rules"
    install -m 644 -D ${driver_source}/install_files/udev/99-razer.rules "$rules_file"
    install -m 755 -D ${driver_source}/install_files/udev/razer_mount "$mount_program"
    substituteInPlace "$rules_file" \
      --replace-fail razer_mount "$mount_program" \
      --replace-fail plugdev ${group_name}
    substituteInPlace "$mount_program" \
      --replace-fail /usr/bin/logger ${util-linux}/bin/logger \
      --replace-fail chgrp ${coreutils}/bin/chgrp \
      --replace-fail "PATH='/sbin:/bin:/usr/sbin:/usr/bin'" "" \
      --replace-fail plugdev ${group_name}
  '';
  pointer_kind = {
    name = group_name;
    matches = [ ''SUBSYSTEMS=="usb|input|hid", ATTRS{idVendor}=="1532"'' ];
  };
in
adapter {
  port = ports.flavors.hardware.peripherals.input.pointers;
  name = "openrazer";
  receivers = [
    ports.flavors.hardware.devices
    ports.flavors.startup.kernel
    ports.flavors.base.hierarchy
  ];
  implementation = _: {
    contributions = [
      (contribution ports.flavors.hardware.devices {
        kinds = [ pointer_kind ];
        rules.derivations = [ pointer_rules ];
      })
      (contribution ports.flavors.startup.kernel {
        modules.sets = [ { path = [ "openrazer" ]; } ];
      })
      (contribution ports.flavors.base.hierarchy {
        programs = [
          openrazer-daemon
          polychromatic
        ];
      })
    ];
  };
}
