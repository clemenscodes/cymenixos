{ cymenixos, ... }:
let
  inherit (builtins) attrNames head parseDrvName;
  node = cymenixos.tree.nodes."flavors/hardware/peripherals/input/keyboards";
  inherit (node.adapters) wooting;
  outcome = wooting.implementation {
    node = { };
    settings = { };
    dependencies = { };
    collection = { };
    entries = {
      flavor = "desktop";
      adapter = "wooting";
    };
    manifest = { };
    context = { };
  };
  inherit (outcome.interface) realization;
  received_value = channel: head realization.${channel};
  program_name = program: (parseDrvName program.name).name;
  switch_program = "${cymenixos.packages.wootswitch}/bin/wootswitch";
in
[
  {
    name = "wooting offers its realization in the channels devices and root";
    outcome = attrNames realization;
    expectation = [
      "devices"
      "root"
    ];
  }
  {
    name = "wooting names the raw devices of both vendors of Wooting as keyboards to configure";
    outcome = (received_value "devices").kinds;
    expectation = [
      {
        name = "keyboard_configuration";
        matches = [
          ''SUBSYSTEM=="hidraw", ATTRS{idVendor}=="03eb"''
          ''SUBSYSTEM=="hidraw", ATTRS{idVendor}=="31e3"''
        ];
      }
    ];
  }
  {
    name = "wooting gives the flavor Wootility, wootswitch and the libraries Wootility loads";
    outcome = map program_name (received_value "root").programs;
    expectation = [
      "wootility"
      "wootswitch"
      "alsa-lib"
      "at-spi2-core"
      "cairo"
      "cups"
      "dbus"
      "eudev"
      "expat"
      "glib"
      "gtk+3"
      "mesa-libgbm"
      "libxkbcommon"
      "nspr"
      "nss"
      "pango"
      "gcc"
      "libx11"
      "libxcomposite"
      "libxdamage"
      "libxext"
      "libxfixes"
      "libxrandr"
      "libxcb"
    ];
  }
  {
    name = "wooting offers the commands of wootswitch that list and switch the profiles";
    outcome = outcome.interface.commands.profiles;
    expectation = {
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
  }
]
