{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos) type;
  file_systems = import ../. { inherit cymenixos; };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = file_systems.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the file systems in userspace are an option of the flavor";
    outcome = file_systems.adapters.name;
    expectation = "optional";
  }
  {
    name = "replacing the file systems in userspace costs an activation";
    outcome = file_systems.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a mount shared with the machine conforms";
    outcome = errors { mount_sharing = "machine"; };
    expectation = [ ];
  }
  {
    name = "a mount shared with its account conforms";
    outcome = errors { mount_sharing = "account"; };
    expectation = [ ];
  }
  {
    name = "a mount shared with everybody is no sharing scope";
    outcome = errors { mount_sharing = "everybody"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a mount sharing that is a boolean is no sharing scope";
    outcome = errors { mount_sharing = true; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the file systems in userspace offer the command that unmounts a mount";
    outcome = attrNames file_systems.interface.fields.commands.type.fields;
    expectation = [ "unmounting" ];
  }
]
