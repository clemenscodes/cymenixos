{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  shares = import ../. { inherit cymenixos; };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = shares.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a share is an entry named share, and a change of its adapter reboots";
    outcome = {
      inherit (shares) entry;
      cost = shares.adapter_cost.name;
    };
    expectation = {
      entry = "share";
      cost = "reboot";
    };
  }
  {
    name = "a share with its mount point and its tag conforms";
    outcome = errors {
      mount_point = "/mnt/host";
      tag = "host";
    };
    expectation = [ ];
  }
  {
    name = "a share without its tag misses a field";
    outcome = errors { mount_point = "/mnt/host"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a share without its mount point misses a field";
    outcome = errors { tag = "host"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a mount point that is a number is a type mismatch";
    outcome = errors {
      mount_point = 1;
      tag = "host";
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a read-only flag is no setting of a share";
    outcome = errors {
      mount_point = "/mnt/host";
      tag = "host";
      read_only = true;
    };
    expectation = [ "field_excess" ];
  }
]
