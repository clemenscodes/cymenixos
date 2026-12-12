{ cymenixos, ... }:
let
  inherit (builtins) filter head parseDrvName;
  node = cymenixos.tree.nodes."flavors/hardware/peripherals/input/keyboards";
  inherit (node.adapters) wooting;
  outcome = wooting.implementation {
    node = { };
    settings = { };
    contributions = [ ];
    dependencies = { };
    collection = { };
    entries = {
      flavor = "desktop";
      adapter = "wooting";
    };
    manifest = { };
    context = { };
  };
  receiver_key = contribution: contribution.receiver.key;
  received_value =
    key:
    let
      receiver_match =
        contribution: receiver_key contribution == "flavors.(flavor).${key}";
    in
    (head (filter receiver_match outcome.contributions)).value;
  program_name = program: (parseDrvName program.name).name;
  switch_program = "${cymenixos.packages.wootswitch}/bin/wootswitch";
in
[
  {
    name = "wooting contributes to the device manager and the hierarchy";
    outcome = map receiver_key outcome.contributions;
    expectation = [
      "flavors.(flavor).hardware.devices"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "wooting names the raw devices of both vendors of Wooting as keyboards to configure";
    outcome = (received_value "hardware.devices").kinds;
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
    outcome = map program_name (received_value "base.hierarchy").programs;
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
      listing = "${switch_program} list --waybar";
      forward_switch = "${switch_program} switch --next";
      backward_switch = "${switch_program} switch --previous";
    };
  }
]
