{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    elemAt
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
  registered = outcome { registry = [ entry ]; } { };
  init = result: (elemAt result.contributions 0).value;
  hierarchy = result: (elemAt result.contributions 1).value;
  daemon = elemAt (init plain).services 0;
  configuration_source =
    result: (elemAt (hierarchy result).configuration_files 0).source;
  authorization = result: (elemAt result.contributions 2).value;
  realization_summary = realization: {
    inherit (realization) resource_name actions group;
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
      inherit (settings_for { }) derivations outputs optimisation;
    };
    expectation = {
      derivations = "collection";
      outputs = "collection";
      optimisation = "manual_control";
    };
  }
  {
    name = "a build that continues after an error conforms";
    outcome = settings_errors { build.error = "continuation"; };
    expectation = [ ];
  }
  {
    name = "a build that reacts to an error with a shrug is no reaction";
    outcome = settings_errors { build.error = "shrug"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a substitution at a mirror is no place of substitution";
    outcome = settings_errors { build.substitution = "mirror"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "outputs that nix burns are no state of outputs";
    outcome = settings_errors { outputs = "burning"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an optimisation by a daemon is no mode of optimisation";
    outcome = settings_errors { optimisation = "daemon"; };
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
    name = "nix contributes to the init, the hierarchy and the authorization";
    outcome = map (
      contribution: concatStringsSep "." contribution.receiver.path
    ) plain.contributions;
    expectation = [
      "flavors.startup.init"
      "flavors.base.hierarchy"
      "flavors.security.authorization"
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
    name = "the hierarchy receives nix, its information and its completions";
    outcome =
      map (program: (parseDrvName program.name).name)
        (hierarchy plain).programs;
    expectation = [
      "nix"
      "nix-info"
      "nix-bash-completions"
    ];
  }
  {
    name = "the hierarchy places the configuration below the etc";
    outcome = map (file: file.path) (hierarchy plain).configuration_files;
    expectation = [ "/etc/nix" ];
  }
  {
    name = "nix builds with 32 accounts of its group by default";
    outcome = {
      count = length (hierarchy plain).service_accounts;
      first = elemAt (hierarchy plain).service_accounts 0;
      last = elemAt (hierarchy plain).service_accounts 31;
    };
    expectation = {
      count = 32;
      first = {
        name = "nixbld1";
        groups = [ "nixbld" ];
      };
      last = {
        name = "nixbld32";
        groups = [ "nixbld" ];
      };
    };
  }
  {
    name = "nix builds with the number of accounts it states";
    outcome =
      map (account: account.name)
        (hierarchy (outcome { build.account_count = 2; } { })).service_accounts;
    expectation = [
      "nixbld1"
      "nixbld2"
    ];
  }
  {
    name = "nix sets no search path without a registry entry";
    outcome = (hierarchy plain).session_variables;
    expectation = [ ];
  }
  {
    name = "a registry entry sets the search path of nix";
    outcome = (hierarchy registered).session_variables;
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
    name = "a substituter changes the configuration";
    outcome =
      configuration_source plain == configuration_source (
        outcome { } { substituters = [ "https://cache.example" ]; }
      );
    expectation = false;
  }
  {
    name = "an optimisation by automation changes the configuration";
    outcome =
      configuration_source plain
      == configuration_source (outcome { optimisation = "automation"; } { });
    expectation = false;
  }
  {
    name = "derivations that nix burns are no state of derivations";
    outcome = settings_errors { derivations = "burning"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "derivations that nix retains change the configuration";
    outcome =
      configuration_source plain
      == configuration_source (outcome { derivations = "retention"; } { });
    expectation = false;
  }
]
