{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (builtins)
    attrNames
    head
    match
    parseDrvName
    ;
  inherit (cymenixos) filling;
  adapter =
    cymenixos.tree.nodes."flavors/display/backlight".adapters.brightnessctl;
  filled_settings =
    value:
    filling {
      type = adapter.settings;
      inherit value;
    };
  outcome = adapter.implementation { settings = filled_settings { }; };
  inherit (outcome.interface) commands;
  devices = head outcome.interface.realization.devices;
  root_work = head outcome.interface.realization.root;
  package_name = package: (parseDrvName package.name).name;
  program_presence = name: path: match ".*/bin/${name}" path != null;
in
[
  {
    name = "brightnessctl uses the brightnessctl of nixpkgs by default";
    outcome = package_name (filled_settings { }).package;
    expectation = "brightnessctl";
  }
  {
    name = "brightnessctl offers a program in the store for every command of the backlight";
    outcome = {
      names = attrNames commands;
      level = program_presence "backlight-level" commands.level;
      setting = program_presence "backlight-setting" commands.setting;
      dimming = program_presence "backlight-dimming" commands.dimming;
      restoration = program_presence "backlight-restoration" commands.restoration;
    };
    expectation = {
      names = [
        "dimming"
        "level"
        "restoration"
        "setting"
      ];
      level = true;
      setting = true;
      dimming = true;
      restoration = true;
    };
  }
  {
    name = "brightnessctl offers the devices and the root of the interface linux alone";
    outcome = adapter.realizations;
    expectation = [
      "devices"
      "root"
    ];
  }
  {
    name = "the rules of the devices and the programs of the root come from brightnessctl";
    outcome = {
      rules = map package_name devices.rules.derivations;
      programs = fixture.program_names [ root_work ];
    };
    expectation = {
      rules = [ "brightnessctl" ];
      programs = [ "brightnessctl" ];
    };
  }
]
