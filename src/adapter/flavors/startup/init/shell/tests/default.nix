{ cymenixos, ... }:
let
  inherit (builtins) elem match;
  inherit (cymenixos) process;
  shell = cymenixos.tree.nodes."flavors/startup/init".adapters.shell;
  offer = value: {
    path = [ "provider" ];
    entry_names = { };
    inherit value;
  };
  userland = {
    shell = {
      program = "/nix/store/a-shell/bin/sh";
      login.paths = [ "/bin/sh" ];
      refusal = "/nix/store/a-shell/bin/nologin";
    };
    packages = [ ];
    configuration_files = [ ];
    privileged_programs = [ ];
    commands = {
      memory_mount = process.invocation "/nix/store/a-mount/bin/mount" [ ];
      directory_creation = process.invocation "/nix/store/a-mkdir/bin/mk" [ ];
    };
  };
  outcome =
    service_values:
    shell.implementation {
      dependencies.realizations = {
        services = map offer service_values;
        root = [ ];
        bootloader = [ ];
        userland = [ (offer userland) ];
      };
      entries.flavor = "console";
    };
  service_work.services = [ { name = "sshd"; } ];
  entry_names =
    map (entry: entry.name)
      (outcome [ ]).interface.generation_entries;
in
[
  {
    name = "the shell of the console is the program of process one and restarts into nothing";
    outcome = {
      program = match ".*/bin/console-shell" (outcome [ ]).interface.program != null;
      inherit ((outcome [ ]).interface) kernel_restart_probe;
      inherit ((outcome [ ])) errors;
    };
    expectation = {
      program = true;
      kernel_restart_probe = null;
      errors = [ ];
    };
  }
  {
    name = "a service handed to the shell of the console is an error, since nothing runs it";
    outcome =
      map (stated_error: stated_error.variant)
        (outcome [ service_work ]).errors;
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the shell of the console offers no realization";
    outcome = (outcome [ ]).interface.realization or { };
    expectation = { };
  }
  {
    name = "the shell of the console composes the root of its flavor with the userland";
    outcome = {
      activation = elem "activation" entry_names;
      switch = elem "switch" entry_names;
    };
    expectation = {
      activation = true;
      switch = true;
    };
  }
]
