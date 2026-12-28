{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    elemAt
    filter
    head
    length
    map
    parseDrvName
    split
    ;
  inherit (cymenixos) filling type;
  adapter = cymenixos.tree.nodes."flavors/package_store".adapters.nix;
  store = cymenixos.tree.ports.flavors.package_store;
  settings_for =
    value:
    filling {
      type = adapter.settings;
      inherit value;
    };
  settings_errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
  node_for =
    value:
    filling {
      type = store.settings;
      inherit value;
    };
  entry = {
    name = "nixpkgs";
    path = "/nix/store/source-nixpkgs";
  };
  outcome =
    stated_settings: stated_node:
    adapter.implementation {
      settings = settings_for stated_settings;
      node = node_for stated_node;
    };
  plain = outcome { } { };
  offer_presence = channel: plain.interface.realization.${channel} != [ ];
  registered = outcome { registry = [ entry ]; } { };
  init = result: head result.interface.realization.services;
  root_work = result: head result.interface.realization.root;
  daemon = elemAt (init plain).services 0;
  configuration_source =
    result: (elemAt (root_work result).configuration_files 0).source;
  authorization = result: head result.interface.realization.authorization;
  realization_summary = realization: {
    inherit (realization) resource_name actions group;
  };
  public_cache = {
    substituters = [ "https://cache.nixos.org/" ];
    public_keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
    ];
  };
  public_cache_node = {
    caches = public_cache.substituters;
    inherit (public_cache) public_keys;
  };
  node_errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = store.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the registry of nix is empty by default";
    outcome = (settings_for { }).registry;
    expectation = [ ];
  }
  {
    name = "nix enables the commands and the flakes by default";
    outcome = (settings_for { }).experimental_features;
    expectation = [
      "nix-command"
      "flakes"
    ];
  }
  {
    name = "nix collects its outputs and its derivations and optimises by hand by default";
    outcome = {
      inherit (settings_for { }) retention optimisation;
    };
    expectation = {
      retention = {
        derivations = false;
        outputs = false;
      };
      optimisation.automation = false;
    };
  }
  {
    name = "a build that continues after an error conforms";
    outcome = settings_errors { build.continuation = true; };
    expectation = [ ];
  }
  {
    name = "the continuation of a build after an error is a boolean, never a text";
    outcome = settings_errors { build.continuation = "shrug"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a substitution at a mirror is no location of substitution";
    outcome = settings_errors { build.substitution = "mirror"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the retention of outputs is a boolean, never a text";
    outcome = settings_errors { retention.outputs = "burning"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the automation of the optimisation is a boolean, never a text";
    outcome = settings_errors { optimisation.automation = "daemon"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a number of accounts that is text is no integer";
    outcome = settings_errors { build.account_count = "many"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a registry entry with a name and a path conforms";
    outcome = settings_errors { registry = [ entry ]; };
    expectation = [ ];
  }
  {
    name = "a registry entry without its path misses a field";
    outcome = settings_errors { registry = [ { name = "nixpkgs"; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a registry entry has no modification time that is text";
    outcome = settings_errors {
      registry = [ (entry // { modification_time = "yesterday"; }) ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "nix offers its realization in the channels services, root and authorization";
    outcome = filter offer_presence (attrNames plain.interface.realization);
    expectation = [
      "authorization"
      "root"
      "services"
    ];
  }
  {
    name = "the init runs the daemon of nix as the service nix_daemon";
    outcome = {
      inherit (daemon) name;
      program = baseNameOf daemon.invocation.program;
      arguments = map (argument: argument.text) daemon.invocation.arguments;
    };
    expectation = {
      name = "nix_daemon";
      program = "nix-daemon";
      arguments = [ "--daemon" ];
    };
  }
  {
    name = "the daemon finds nix, ssh, gzip and xz in its path";
    outcome = length (split ":" daemon.invocation.environment.PATH) / 2 + 1;
    expectation = 4;
  }
  {
    name = "the root receives nix, its information and its completions";
    outcome =
      map (program: (parseDrvName program.name).name)
        (root_work plain).programs;
    expectation = [
      "nix"
      "nix-info"
      "nix-bash-completions"
      "nix-zsh-completions"
    ];
  }
  {
    name = "the root writes the configuration below the etc";
    outcome = map (file: file.path) (root_work plain).configuration_files;
    expectation = [ "/etc/nix" ];
  }
  {
    name = "nix builds with 32 accounts of its group by default";
    outcome = {
      count = length (root_work plain).service_accounts;
      first_account = elemAt (root_work plain).service_accounts 0;
      last_account = elemAt (root_work plain).service_accounts 31;
    };
    expectation = {
      count = 32;
      first_account = {
        name = "nixbld1";
        groups = [ "nixbld" ];
      };
      last_account = {
        name = "nixbld32";
        groups = [ "nixbld" ];
      };
    };
  }
  {
    name = "nix builds with the number of accounts it states";
    outcome =
      map (account: account.name)
        (root_work (outcome { build.account_count = 2; } { })).service_accounts;
    expectation = [
      "nixbld1"
      "nixbld2"
    ];
  }
  {
    name = "nix sets no search path without a registry entry";
    outcome = (root_work plain).session_variables;
    expectation = [ ];
  }
  {
    name = "a registry entry sets the search path of nix";
    outcome = (root_work registered).session_variables;
    expectation = [
      {
        name = "NIX_PATH";
        value = "nixpkgs=/nix/store/source-nixpkgs";
      }
    ];
  }
  {
    name = "a registry entry changes the configuration";
    outcome = configuration_source plain == configuration_source registered;
    expectation = false;
  }
  {
    name = "the authorization realizes the use and the administration by groups";
    outcome = map realization_summary (authorization plain).realizations;
    expectation = [
      {
        resource_name = "package_store";
        actions = [ "use" ];
        group = "package_store";
      }
      {
        resource_name = "package_store";
        actions = [ "administer" ];
        group = "package_store_administration";
      }
    ];
  }
  {
    name = "a node that states trusted accounts is refused";
    outcome = node_errors { accounts.trust = [ "alice" ]; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a cache changes the configuration";
    outcome =
      configuration_source plain
      == configuration_source (outcome { } { caches = [ "https://cache.example" ]; });
    expectation = false;
  }
  {
    name = "nix substitutes from its public cache where the port states no caches";
    outcome =
      configuration_source plain
      == configuration_source (outcome { } public_cache_node);
    expectation = true;
  }
  {
    name = "a public cache of nix that is empty changes the configuration";
    outcome =
      configuration_source plain == configuration_source (
        outcome {
          substitution.public_cache = {
            substituters = [ ];
            public_keys = [ ];
          };
        } { }
      );
    expectation = false;
  }
  {
    name = "an optimisation by automation changes the configuration";
    outcome =
      configuration_source plain
      == configuration_source (outcome { optimisation.automation = true; } { });
    expectation = false;
  }
  {
    name = "the retention of derivations is a boolean, never a text";
    outcome = settings_errors { retention.derivations = "burning"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "derivations that nix retains change the configuration";
    outcome =
      configuration_source plain
      == configuration_source (outcome { retention.derivations = true; } { });
    expectation = false;
  }
  {
    name = "nix runs the daemon of its package";
    outcome = baseNameOf daemon.invocation.program;
    expectation = "nix-daemon";
  }
  {
    name =
      "nix falls back to a build without sandbox, substitutes without "
      + "a fallback and bounds no free space by default";
    outcome = {
      inherit (settings_for { }) substitution free_space;
      inherit ((settings_for { }).build) sandbox;
    };
    expectation = {
      sandbox.fallback = true;
      substitution = {
        inherit public_cache;
        fallback = false;
        timeout = null;
      };
      free_space = {
        minimum = null;
        maximum = null;
      };
    };
  }
  {
    name = "the fallback of a sandbox is a boolean, never a text";
    outcome = settings_errors { build.sandbox.fallback = "shrug"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a sandbox fallback that nix refuses changes the configuration";
    outcome =
      configuration_source plain
      == configuration_source (outcome { build.sandbox.fallback = false; } { });
    expectation = false;
  }
  {
    name = "a substitution timeout changes the configuration";
    outcome =
      configuration_source plain == configuration_source (
        outcome { substitution.timeout.milliseconds = 5000; } { }
      );
    expectation = false;
  }
  {
    name = "a minimum of free space changes the configuration";
    outcome =
      configuration_source plain == configuration_source (
        outcome { free_space.minimum.bytes = 1073741824; } { }
      );
    expectation = false;
  }
  {
    name = "the defaults of the store equal the values they state";
    outcome =
      configuration_source plain == configuration_source (
        outcome { } {
          build = {
            cores = 0;
            sandbox = "isolation";
          };
          signatures = true;
        }
      );
    expectation = true;
  }
  {
    name = "a number of cores changes the configuration";
    outcome =
      configuration_source plain
      == configuration_source (outcome { } { build.cores = 4; });
    expectation = false;
  }
  {
    name = "a number of jobs changes the configuration";
    outcome =
      configuration_source plain
      == configuration_source (outcome { } { build.jobs = 2; });
    expectation = false;
  }
  {
    name = "a relaxed sandbox changes the configuration";
    outcome =
      configuration_source plain
      == configuration_source (outcome { } { build.sandbox = "relaxation"; });
    expectation = false;
  }
  {
    name = "signatures the store omits change the configuration";
    outcome =
      configuration_source plain
      == configuration_source (outcome { } { signatures = false; });
    expectation = false;
  }
  {
    name = "a build machine changes the configuration";
    outcome =
      configuration_source plain == configuration_source (
        outcome { } {
          build.machines = [
            {
              address = "ssh://builder";
              systems = [ "x86_64-linux" ];
            }
          ];
        }
      );
    expectation = false;
  }
  {
    name = "nix schedules no collection by default";
    outcome = plain.interface.realization.tasks;
    expectation = [ ];
  }
  {
    name = "nix refuses a collection older than half a day, since it counts whole days";
    outcome =
      map (entry: entry.variant)
        (outcome { } {
          collection = {
            time.hour = 4;
            age.milliseconds = 43200000;
          };
        }).errors;
    expectation = [ "type_mismatch" ];
  }
  {
    name = "nix admits a collection without an age and one of thirty days";
    outcome =
      map
        (stated_collection: (outcome { } { collection = stated_collection; }).errors)
        [
          { time.hour = 4; }
          {
            time.hour = 4;
            age.milliseconds = 2592000000;
          }
        ];
    expectation = [
      [ ]
      [ ]
    ];
  }
  {
    name = "a collection schedules nix-collect-garbage with its age in days";
    outcome =
      let
        result = outcome { } {
          collection = {
            time.hour = 4;
            age.milliseconds = 2592000000;
          };
        };
        task = elemAt (head result.interface.realization.tasks).tasks 0;
      in
      {
        inherit (task) name time;
        program = baseNameOf task.invocation.program;
        arguments = map (argument: argument.text) task.invocation.arguments;
      };
    expectation = {
      name = "package_store_collection";
      time = {
        hour = 4;
        minute = 0;
      };
      program = "nix-collect-garbage";
      arguments = [
        "--delete-older-than"
        "30d"
      ];
    };
  }
]
