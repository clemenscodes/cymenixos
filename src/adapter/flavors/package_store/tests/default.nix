{ core }:
let
  inherit (core.module_system) filling;
  package_store = import ../. { inherit core; };
  nix = import ../nix {
    inherit core;
    ports = { };
    packages = { };
  };
  store_settings = filling {
    type = package_store.settings;
    value = { };
  };
  nix_settings = filling {
    type = nix.settings;
    value = { };
  };
in
[
  {
    name = "a package store states no accounts beside the grants";
    outcome = store_settings ? accounts;
    expectation = false;
  }
  {
    name =
      "nix builds with 32 accounts, halts on errors "
      + "and substitutes on the machine";
    outcome = nix_settings.build;
    expectation = {
      account_count = 32;
      error = "halt";
      substitution = "machine";
    };
  }
]
