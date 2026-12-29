{ core, packages, ... }:
let
  inherit (builtins) head;
  inherit (core) process;
  absent_pools = import ../. {
    inherit packages process;
    invocation_program = import ../../invocation_program {
      inherit packages process;
    };
  };
  mount_offer = pool: mount_points: {
    entry_names = { inherit pool; };
    value = { inherit mount_points; };
  };
  root_offer = mount_offer "system" [ "/" ];
  path_offer = path: {
    entry_names = { };
    value.required_paths = [ path ];
  };
  activation_offer = pool: mount_point: {
    entry_names = { inherit pool; };
    value.mounts = [
      {
        inherit mount_point;
        invocations = [ (process.invocation "/bin/mount" [ mount_point ]) ];
      }
    ];
  };
  mount_necessity = mount: (head mount.invocations).necessity or "root";
  argument_text = argument: argument.text;
  presence_arguments =
    paths: arguments:
    map (invocation: map argument_text invocation.arguments) (
      absent_pools.presence_invocations {
        name = "backup";
        inherit paths;
        invocation = process.invocation "/bin/backup" arguments;
      }
    );
in
[
  {
    name = "a pool of data is dispensable, the pool of the root is not";
    outcome = absent_pools.dispensable_pools [
      root_offer
      (mount_offer "data" [ "/mnt/data" ])
    ];
    expectation = [ "data" ];
  }
  {
    name = "a pool below a directory of the system is required";
    outcome = absent_pools.dispensable_pools [
      root_offer
      (mount_offer "data" [
        "/mnt/data"
        "/var/lib/images"
      ])
    ];
    expectation = [ ];
  }
  {
    name = "a pool that contains a required path is required";
    outcome = absent_pools.dispensable_pools [
      root_offer
      (mount_offer "state" [ "/persist" ])
      (path_offer "/persist/etc")
    ];
    expectation = [ ];
  }
  {
    name = "a pool without a mount point is required";
    outcome = absent_pools.dispensable_pools [ (mount_offer "data" [ ]) ];
    expectation = [ ];
  }
  {
    name = "the start covers the mount of a pool of data, never one of the system";
    outcome = map mount_necessity (
      absent_pools.mount_invocations [
        (activation_offer "data" "/mnt/data")
        (activation_offer "system" "/boot")
        (activation_offer "state" "/persist")
        (path_offer "/persist/swap")
      ]
    );
    expectation = [
      "none"
      "root"
      "root"
    ];
  }
  {
    name = "a service names the paths it states and those of its arguments outside the system";
    outcome =
      presence_arguments
        [ "/mnt/data/photos" ]
        [
          "--source=/mnt/data/music"
          "/etc/backup.conf"
        ];
    expectation = [
      [
        "backup"
        "/mnt/data/photos"
        "/mnt/data/music"
      ]
    ];
  }
  {
    name = "a service of the system alone needs no check";
    outcome = presence_arguments [ ] [ "/etc/backup.conf" ];
    expectation = [ ];
  }
]
