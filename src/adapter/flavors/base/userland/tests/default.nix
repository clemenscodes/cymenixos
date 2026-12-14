{ cymenixos, ... }:
let
  inherit (builtins) attrNames map;
  inherit (cymenixos) process type;
  userland = import ../. { inherit cymenixos; };
  work = cymenixos.linux.structures.channels.userland;
  shell = {
    program = "/nix/store/a-shell/bin/sh";
    login = {
      default_path = "/bin/sh";
      paths = [ "/bin/sh" ];
    };
    refusal = "/usr/bin/nologin";
  };
  commands = {
    memory_mount = process.invocation "/nix/store/a-mount/bin/mount" [ ];
    directory_creation = process.invocation "/nix/store/a-mkdir/bin/mkdir" [ ];
  };
  interface = {
    inherit shell commands;
    packages = [ ];
    configuration_files = [ ];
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
        type = cymenixos.linux.structures.channels.userland;
        inherit value;
      }
    );
in
[
  {
    name = "a flavor may leave its userland out";
    outcome = userland.adapters.name;
    expectation = "optional";
  }
  {
    name = "replacing the userland costs an activation";
    outcome = userland.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the userland has no entry, dependency or interface, and its settings state programs";
    outcome = {
      inherit (userland) entry dependencies;
      settings = attrNames userland.settings.fields;
      interface = attrNames userland.interface.fields;
    };
    expectation = {
      entry = null;
      dependencies = { };
      settings = [ "programs" ];
      interface = [ ];
    };
  }
  {
    name = "a userland of Linux offers its shell, its packages, its files and its commands";
    outcome = attrNames work.fields;
    expectation = [
      "commands"
      "configuration_files"
      "packages"
      "privileged_programs"
      "shell"
    ];
  }
  {
    name = "the shell of a userland is its program, its login and its refusal";
    outcome = attrNames work.fields.shell.type.fields;
    expectation = [
      "login"
      "program"
      "refusal"
    ];
  }
  {
    name = "the login of a userland is its default path and the paths of its login shells";
    outcome = attrNames work.fields.shell.type.fields.login.type.fields;
    expectation = [
      "default_path"
      "paths"
    ];
  }
  {
    name = "the commands of the userland mount and create";
    outcome = attrNames work.fields.commands.type.fields;
    expectation = [
      "directory_creation"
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
          directory_creation = "mkdir";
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
