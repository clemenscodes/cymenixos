{ core, platform }:
let
  inherit (builtins) attrNames map;
  inherit (core.module_system) type;
  inherit (core) process;
  userland = import ../. { inherit core platform; };
  shell = {
    program = "/nix/store/a-shell/bin/sh";
    login_paths = [ "/bin/sh" ];
    refusal = "/nix/store/a-shell/bin/nologin";
  };
  commands = {
    memory_mount = process.invocation "/nix/store/a-mount/bin/mount" [ ];
    directory_creation = process.invocation "/nix/store/a-mkdir/bin/mkdir" [ ];
    marker = process.invocation "/nix/store/a-true/bin/true" [ ];
  };
  interface = {
    inherit shell commands;
    packages = [ ];
    privileged_programs = [
      {
        path = "/usr/bin/su";
        source = "/nix/store/a-shadow/bin/su";
      }
    ];
  };
  interface_errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = userland.interface;
        inherit value;
      }
    );
in
[
  {
    name = "every flavor with a base requires its userland";
    outcome = userland.presence.name;
    expectation = "requirement";
  }
  {
    name = "replacing the userland costs an activation";
    outcome = userland.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the userland has no entry, no setting and no dependency";
    outcome = {
      inherit (userland) entry dependencies;
      settings = userland.settings.fields;
    };
    expectation = {
      entry = null;
      dependencies = { };
      settings = { };
    };
  }
  {
    name = "the userland offers its shell, its packages and its commands";
    outcome = attrNames userland.interface.fields;
    expectation = [
      "commands"
      "packages"
      "privileged_programs"
      "shell"
    ];
  }
  {
    name = "the shell of a userland is its program, its paths and its refusal";
    outcome = attrNames userland.interface.fields.shell.type.fields;
    expectation = [
      "login_paths"
      "program"
      "refusal"
    ];
  }
  {
    name = "the commands of the userland mount, create and mark";
    outcome = attrNames userland.interface.fields.commands.type.fields;
    expectation = [
      "directory_creation"
      "marker"
      "memory_mount"
    ];
  }
  {
    name = "an interface with its shell, packages and commands conforms";
    outcome = interface_errors interface;
    expectation = [ ];
  }
  {
    name = "an interface without its shell misses a field";
    outcome = interface_errors (removeAttrs interface [ "shell" ]);
    expectation = [ "field_absence" ];
  }
  {
    name = "a command that is text is no invocation";
    outcome = interface_errors (
      interface
      // {
        commands = commands // {
          marker = "true";
        };
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a package that is text is no derivation";
    outcome = interface_errors (interface // { packages = [ "busybox" ]; });
    expectation = [ "type_mismatch" ];
  }
]
