{ cymenixos, ... }:
let
  inherit (cymenixos.packages)
    alsa-lib
    at-spi2-core
    cairo
    callPackage
    cups
    dbus
    eudev
    expat
    glib
    gtk3
    libgbm
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxkbcommon
    libxrandr
    nspr
    nss
    pango
    stdenv
    wootswitch
    ;
  inherit (cymenixos)
    adapter
    ports
    ;
  wootility = callPackage ./wootility { };
  libraries = [
    alsa-lib
    at-spi2-core
    cairo
    cups.lib
    dbus.lib
    eudev
    expat
    glib
    gtk3
    libgbm
    libxkbcommon
    nspr
    nss
    pango
    stdenv.cc.cc.lib
    libx11
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxrandr
    libxcb
  ];
  vendors = [
    "03eb"
    "31e3"
  ];
  vendor_match = vendor: ''SUBSYSTEM=="hidraw", ATTRS{idVendor}=="${vendor}"'';
  keyboard_kind = {
    name = "keyboard_configuration";
    matches = map vendor_match vendors;
  };
  switch_program = "${wootswitch}/bin/wootswitch";
  profile_commands = {
    listing = [
      switch_program
      "list"
      "--waybar"
    ];
    forward_switch = [
      switch_program
      "switch"
      "--next"
    ];
    backward_switch = [
      switch_program
      "switch"
      "--previous"
    ];
  };
in
adapter {
  port = ports.flavors.hardware.peripherals.input.keyboards;
  name = "wooting";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "devices"
    "root"
  ];
  required_realizations = [ "root" ];
  implementation = _: {
    interface = {
      commands.profiles = profile_commands;
      realization = {
        devices = [ { kinds = [ keyboard_kind ]; } ];
        root = [
          {
            programs = [
              wootility
              wootswitch
            ]
            ++ libraries;
          }
        ];
      };
    };
  };
}
