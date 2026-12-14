{ cymenixos }:
let
  greeter_probe = cymenixos.tree.families."flavors/display/manager/greeter_probe";
  stated_probe = greeter_probe.probe {
    hyprland = { };
    sway = { };
  };
in
[
  {
    name = "the probe of the greeter names every declared session";
    outcome = {
      inherit (stated_probe) name expectation;
    };
    expectation = {
      name = "greeter_session";
      expectation = "greeter lists hyprland, sway only";
    };
  }
]
