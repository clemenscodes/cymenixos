{ cymenixos }:
let
  inherit (cymenixos) filling type;
  inherit (builtins) attrNames;
  package_manager = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
in
[
  {
    name = "the package manager of an account is an option of the flavor";
    outcome = package_manager.adapters.name;
    expectation = "list";
  }
  {
    name = "a change of the package manager of an account needs an activation";
    outcome = package_manager.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the package manager of an account is a role of an account";
    outcome = map marker_name package_manager.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "every package manager of an account is one of a list of adapters";
    outcome = package_manager.adapters.name;
    expectation = "list";
  }
  {
    name = "the package managers name no default package manager by default";
    outcome =
      (filling {
        type = package_manager.settings;
        value = { };
      }).default_package_manager;
    expectation = null;
  }
  {
    name =
      "the package manager offers the interface of an application with its aliases and the"
      + " collections of directories it retains";
    outcome = attrNames package_manager.interface.fields;
    expectation = [
      "aliases"
      "application"
      "collections"
      "default_selection"
    ];
  }
  {
    name = "a collection of a package manager without its path misses a field";
    outcome = map (stated_error: stated_error.variant) (
      type.errors {
        type = package_manager.interface;
        value = {
          application.command = "nix";
          collections = [ { name = "machine_configuration"; } ];
        };
      }
    );
    expectation = [ "field_absence" ];
  }
]
