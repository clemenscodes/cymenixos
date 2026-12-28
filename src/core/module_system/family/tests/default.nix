{ module_system }:
let
  inherit (module_system) family;
in
[
  {
    name = "a family retains its parts and is marked as a family";
    outcome = family { menu = "grub.cfg"; };
    expectation = {
      menu = "grub.cfg";
      module_system_variant = "family";
    };
  }
]
