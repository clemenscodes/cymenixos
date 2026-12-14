{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  package_store = import ../. { inherit cymenixos; };
  nix = import ../nix {
    cymenixos = cymenixos // {
      ports = { };
    };
  };
  store_settings = filling {
    type = package_store.settings;
    value = { };
  };
  nix_settings = filling {
    type = nix.settings;
    value = { };
  };
  store_errors =
    value:
    let
      arguments = {
        type = package_store.settings;
        inherit value;
      };
    in
    map (entry: entry.variant) (
      type.errors arguments ++ type.specification_errors arguments
    );
in
[
  {
    name = "a package store states no accounts beside the grants";
    outcome = store_settings ? accounts;
    expectation = false;
  }
  {
    name =
      "nix builds with 32 accounts, halts on errors, "
      + "substitutes on the machine and permits a build without sandbox";
    outcome = nix_settings.build;
    expectation = {
      account_count = 32;
      continuation = false;
      substitution = "machine";
      sandbox.fallback = true;
    };
  }
  {
    name = "a package store names no cache and no key by default";
    outcome = {
      inherit (store_settings) caches public_keys;
    };
    expectation = {
      caches = [ ];
      public_keys = [ ];
    };
  }
  {
    name =
      "a package store builds on every core in a sandbox, "
      + "requires signatures and collects nothing by default";
    outcome = {
      inherit (store_settings) signatures collection;
      inherit (store_settings.build)
        cores
        jobs
        sandbox
        machines
        ;
    };
    expectation = {
      signatures = true;
      collection = null;
      cores = 0;
      jobs = null;
      sandbox = "isolation";
      machines = [ ];
    };
  }
  {
    name = "a sandbox that leaks is no mode of the sandbox";
    outcome = store_errors { build.sandbox = "leak"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a collection without its time misses a field";
    outcome = store_errors { collection = { }; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a collection older than half a day conforms, since the port counts no days";
    outcome = store_errors {
      collection = {
        time.hour = 4;
        age.milliseconds = 43200000;
      };
    };
    expectation = [ ];
  }
  {
    name = "a collection older than thirty days conforms";
    outcome = store_errors {
      collection = {
        time.hour = 4;
        age.milliseconds = 2592000000;
      };
    };
    expectation = [ ];
  }
  {
    name = "a build machine without its address misses a field";
    outcome = store_errors { build.machines = [ { systems = [ ]; } ]; };
    expectation = [ "field_absence" ];
  }
]
