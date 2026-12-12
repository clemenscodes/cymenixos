{ cymenixos, ... }:
let
  inherit (builtins) filter head;
  ports = {
    system.storage.persistence = {
      key = "system.storage.persistence";
      dependencies = { };
    };
    flavors = {
      startup.initramfs.key = "flavors.(flavor).startup.initramfs";
      base.hierarchy.key = "flavors.(flavor).base.hierarchy";
    };
  };
  bind_mount = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages = {
        inherit (cymenixos.packages) lib;
        coreutils = "/coreutils";
        util-linux = "/util-linux";
        writeShellApplication = program: "/${program.name}\n${program.text}";
      };
      account_home = name: "/home/${name}";
    };
  };
  partition_location = {
    pool = "system";
    partition = "data";
    volume = null;
    subvolume = null;
  };
  persisted_directory = {
    path = "/var/lib";
    mode = "0700";
    owner = null;
  };
  checkout_directory = {
    path = "/home/dave/.local/src";
    mode = "0700";
    owner = "dave";
  };
  persisted_file = {
    path = "/etc/machine-id";
    directory_mode = "0755";
  };
  file_system = {
    mount_point = "/persist";
    mount_plan = "initramfs";
    subvolumes.keep.mount_point = "/keep";
  };
  outcome =
    {
      location ? partition_location,
      directories ? [ ],
      files ? [ ],
      partition_file_systems ? {
        "system.data" = file_system;
      },
      volume_file_systems ? { },
      preferences ? { },
      received ? [ ],
    }:
    bind_mount.implementation {
      node = { inherit location directories files; };
      dependencies = {
        inherit partition_file_systems volume_file_systems preferences;
      };
      contributions = received;
    };
  root_steps =
    arguments: (head (outcome arguments).contributions).value.steps.root;
  home_persistence = directories: files: {
    persistence = { inherit directories files; };
  };
  key_path = "/home/alice/.config/sops/age/keys.txt";
  key_home = home_persistence [ ".gnupg" ] [ ".config/sops/age/keys.txt" ];
  alice_preferences."desktop.alice" = [ key_home ];
  receiver_key = contribution: contribution.receiver.key;
  hierarchy_key = "flavors.(flavor).base.hierarchy";
  receiver_keys = arguments: map receiver_key (outcome arguments).contributions;
  start_steps =
    arguments:
    let
      hierarchy_presence = stated: receiver_key stated == hierarchy_key;
      inherit (outcome arguments) contributions;
      hierarchy = head (filter hierarchy_presence contributions);
    in
    hierarchy.value.steps.start;
  step_names = arguments: map (step: step.name) (root_steps arguments);
  step_record = step: {
    inherit (step) name predecessors;
    inherit (step.invocation) program;
    arguments = map (argument: argument.text) step.invocation.arguments;
  };
  step_named =
    name: arguments: head (filter (step: step.name == name) (root_steps arguments));
  error_place = entry: { inherit (entry) variant path; };
in
[
  {
    name =
      "a bind_mount belongs to the persistence and reaches the initramfs"
      + " and the hierarchy";
    outcome = {
      port = bind_mount.port.key;
      inherit (bind_mount) name;
      receivers = map (receiver: receiver.key) bind_mount.receivers;
    };
    expectation = {
      port = "system.storage.persistence";
      name = "bind_mount";
      receivers = [
        "flavors.(flavor).startup.initramfs"
        "flavors.(flavor).base.hierarchy"
      ];
    };
  }
  {
    name = "a persistence without directories and files yields no step";
    outcome = root_steps { };
    expectation = [ ];
  }
  {
    name = "a directory is created in the location, behind its mount";
    outcome = step_record (
      step_named "persistence /var/lib directory" {
        directories = [ persisted_directory ];
      }
    );
    expectation = {
      name = "persistence /var/lib directory";
      predecessors = [ "mount /persist" ];
      program = "/coreutils/bin/install";
      arguments = [
        "--directory"
        "--mode=0700"
        "/mnt-root/persist/var/lib"
      ];
    };
  }
  {
    name = "a directory is bound into the root behind its creation";
    outcome = step_record (
      step_named "persistence /var/lib" {
        directories = [ persisted_directory ];
      }
    );
    expectation = {
      name = "persistence /var/lib";
      predecessors = [
        "root"
        "persistence /var/lib directory"
        "persistence ancestor /var mode"
      ];
      program = "/util-linux/bin/mount";
      arguments = [
        "--bind"
        "--mkdir"
        "/mnt-root/persist/var/lib"
        "/mnt-root/var/lib"
      ];
    };
  }
  {
    name = "every ancestor of a directory is created, owned and moded alike";
    outcome = step_names { directories = [ persisted_directory ]; };
    expectation = [
      "persistence /var/lib directory"
      "persistence ancestor /var"
      "persistence ancestor /var owner"
      "persistence ancestor /var mode"
      "persistence /var/lib"
    ];
  }
  {
    name = "an ancestor takes its owner and mode from the location";
    outcome = map step_record [
      (step_named "persistence ancestor /var owner" {
        directories = [ persisted_directory ];
      })
      (step_named "persistence ancestor /var mode" {
        directories = [ persisted_directory ];
      })
    ];
    expectation = [
      {
        name = "persistence ancestor /var owner";
        predecessors = [
          "persistence ancestor /var"
          "persistence /var/lib directory"
        ];
        program = "/coreutils/bin/chown";
        arguments = [
          "--reference=/mnt-root/persist/var"
          "/mnt-root/var"
        ];
      }
      {
        name = "persistence ancestor /var mode";
        predecessors = [ "persistence ancestor /var owner" ];
        program = "/coreutils/bin/chmod";
        arguments = [
          "--reference=/mnt-root/persist/var"
          "/mnt-root/var"
        ];
      }
    ];
  }
  {
    name = "a file is touched in the location and in the root, then bound";
    outcome = map step_record [
      (step_named "persistence /etc/machine-id files" {
        files = [ persisted_file ];
      })
      (step_named "persistence /etc/machine-id" {
        files = [ persisted_file ];
      })
    ];
    expectation = [
      {
        name = "persistence /etc/machine-id files";
        predecessors = [
          "persistence /etc/machine-id directories"
          "persistence ancestor /etc mode"
        ];
        program = "/coreutils/bin/touch";
        arguments = [
          "/mnt-root/persist/etc/machine-id"
          "/mnt-root/etc/machine-id"
        ];
      }
      {
        name = "persistence /etc/machine-id";
        predecessors = [ "persistence /etc/machine-id files" ];
        program = "/util-linux/bin/mount";
        arguments = [
          "--bind"
          "/mnt-root/persist/etc/machine-id"
          "/mnt-root/etc/machine-id"
        ];
      }
    ];
  }
  {
    name = "two persisted paths below one ancestor share its steps";
    outcome = step_names {
      directories = [
        persisted_directory
        {
          path = "/var/log";
          mode = "0755";
          owner = null;
        }
      ];
    };
    expectation = [
      "persistence /var/lib directory"
      "persistence /var/log directory"
      "persistence ancestor /var"
      "persistence ancestor /var owner"
      "persistence ancestor /var mode"
      "persistence /var/lib"
      "persistence /var/log"
    ];
  }
  {
    name = "a location on the root waits for the step root";
    outcome =
      (step_record (
        step_named "persistence /var/lib directory" {
          directories = [ persisted_directory ];
          partition_file_systems."system.data".mount_point = "/";
        }
      )).predecessors;
    expectation = [ "root" ];
  }
  {
    name = "a location on the root joins its paths without a second slash";
    outcome =
      (step_record (
        step_named "persistence /var/lib directory" {
          directories = [ persisted_directory ];
          partition_file_systems."system.data".mount_point = "/";
        }
      )).arguments;
    expectation = [
      "--directory"
      "--mode=0700"
      "/mnt-root/var/lib"
    ];
  }
  {
    name = "a subvolume of the file system locates the persistence by its mount";
    outcome = step_record (
      step_named "persistence /var/lib directory" {
        location = partition_location // {
          subvolume = "keep";
        };
        directories = [ persisted_directory ];
      }
    );
    expectation = {
      name = "persistence /var/lib directory";
      predecessors = [ "mount /keep" ];
      program = "/coreutils/bin/install";
      arguments = [
        "--directory"
        "--mode=0700"
        "/mnt-root/keep/var/lib"
      ];
    };
  }
  {
    name = "a volume locates the persistence in the file system of the volume";
    outcome =
      (step_record (
        step_named "persistence /var/lib directory" {
          location = partition_location // {
            volume = "home";
          };
          directories = [ persisted_directory ];
          partition_file_systems = { };
          volume_file_systems."system.data.home" = {
            mount_point = "/home";
            mount_plan = "initramfs";
          };
        }
      )).predecessors;
    expectation = [ "mount /home" ];
  }
  {
    name = "every step of the persistence reaches the initramfs";
    outcome =
      map (contribution: contribution.receiver.key)
        (outcome {
          directories = [ persisted_directory ];
        }).contributions;
    expectation = [ "flavors.(flavor).startup.initramfs" ];
  }
  {
    name =
      "a location on a file system that the start mounts, such as an ext4 or a vfat beside the"
      + " root, is a type mismatch of the location, since the initramfs binds before the start";
    outcome =
      let
        result = outcome {
          partition_file_systems."system.data" = {
            mount_point = "/persist";
            mount_plan = "start";
          };
          directories = [ persisted_directory ];
        };
      in
      {
        errors = map error_place result.errors;
        contributions = result.contributions or [ ];
      };
    expectation = {
      errors = [
        {
          variant = "type_mismatch";
          path = [ "location" ];
        }
      ];
      contributions = [ ];
    };
  }
  {
    name = "a location on the root binds in the initramfs whatever the plan of its file system";
    outcome =
      (outcome {
        partition_file_systems."system.data".mount_point = "/";
        directories = [ persisted_directory ];
      }).errors or [ ];
    expectation = [ ];
  }
  {
    name = "a location without its file system is a type mismatch of the location";
    outcome =
      let
        result = outcome {
          partition_file_systems = { };
          directories = [ persisted_directory ];
        };
      in
      {
        errors = map error_place result.errors;
        contributions = result.contributions or [ ];
      };
    expectation = {
      errors = [
        {
          variant = "type_mismatch";
          path = [ "location" ];
        }
      ];
      contributions = [ ];
    };
  }
  {
    name = "a subvolume that the file system lacks is a type mismatch too";
    outcome =
      map error_place
        (outcome {
          location = partition_location // {
            subvolume = "absent";
          };
        }).errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "location" ];
      }
    ];
  }
  {
    name = "a path of a home that leaves the home is refused and never bound";
    outcome =
      let
        result = outcome {
          preferences."desktop.alice" = [
            (home_persistence [ "../../etc" ] [ "/etc/shadow" ])
          ];
        };
      in
      {
        errors = map error_place result.errors;
        contributions = result.contributions or [ ];
      };
    expectation = {
      errors = [
        {
          variant = "type_mismatch";
          path = [
            "preferences"
            "alice"
            "persistence"
            "directories"
          ];
        }
        {
          variant = "type_mismatch";
          path = [
            "preferences"
            "alice"
            "persistence"
            "files"
          ];
        }
      ];
      contributions = [ ];
    };
  }
  {
    name = "the home of an account is created in the location as its own";
    outcome = step_record (
      step_named "persistence home alice" { preferences = alice_preferences; }
    );
    expectation = {
      name = "persistence home alice";
      predecessors = [ "mount /persist" ];
      program = "/coreutils/bin/install";
      arguments = [
        "--directory"
        "--mode=0700"
        "/mnt-root/persist/home/alice"
      ];
    };
  }
  {
    name = "a directory of a home is created in the location behind the home";
    outcome = step_record (
      step_named "persistence /home/alice/.gnupg directory" {
        preferences = alice_preferences;
      }
    );
    expectation = {
      name = "persistence /home/alice/.gnupg directory";
      predecessors = [
        "mount /persist"
        "persistence home alice"
      ];
      program = "/coreutils/bin/install";
      arguments = [
        "--directory"
        "--mode=0700"
        "/mnt-root/persist/home/alice/.gnupg"
      ];
    };
  }
  {
    name = "the paths of a home are kept beside the paths of the machine";
    outcome = step_names {
      directories = [ persisted_directory ];
      preferences = alice_preferences;
    };
    expectation = [
      "persistence home alice"
      "persistence /var/lib directory"
      "persistence /home/alice/.gnupg directory"
      "persistence /home/alice/.config/sops/age/keys.txt directories"
      "persistence ancestor /var"
      "persistence ancestor /var owner"
      "persistence ancestor /var mode"
      "persistence ancestor /home"
      "persistence ancestor /home owner"
      "persistence ancestor /home mode"
      "persistence ancestor /home/alice"
      "persistence ancestor /home/alice owner"
      "persistence ancestor /home/alice mode"
      "persistence ancestor /home/alice/.config"
      "persistence ancestor /home/alice/.config owner"
      "persistence ancestor /home/alice/.config mode"
      "persistence ancestor /home/alice/.config/sops"
      "persistence ancestor /home/alice/.config/sops owner"
      "persistence ancestor /home/alice/.config/sops mode"
      "persistence ancestor /home/alice/.config/sops/age"
      "persistence ancestor /home/alice/.config/sops/age owner"
      "persistence ancestor /home/alice/.config/sops/age mode"
      "persistence /var/lib"
      "persistence /home/alice/.gnupg"
      "persistence /home/alice/.config/sops/age/keys.txt files"
      "persistence /home/alice/.config/sops/age/keys.txt"
    ];
  }
  {
    name = "a file of a home is bound like a file of the machine";
    outcome = step_record (
      step_named "persistence /home/alice/.config/sops/age/keys.txt" {
        preferences = alice_preferences;
      }
    );
    expectation = {
      name = "persistence /home/alice/.config/sops/age/keys.txt";
      predecessors = [ "persistence ${key_path} files" ];
      program = "/util-linux/bin/mount";
      arguments = [
        "--bind"
        "/mnt-root/persist/home/alice/.config/sops/age/keys.txt"
        "/mnt-root/home/alice/.config/sops/age/keys.txt"
      ];
    };
  }
  {
    name = "a path that one account persists in two flavors is bound once";
    outcome = step_names {
      preferences = {
        "desktop.alice" = [ (home_persistence [ ".gnupg" ] [ ]) ];
        "gaming.alice" = [ (home_persistence [ ".gnupg" ] [ ]) ];
      };
    };
    expectation = [
      "persistence home alice"
      "persistence /home/alice/.gnupg directory"
      "persistence ancestor /home"
      "persistence ancestor /home owner"
      "persistence ancestor /home mode"
      "persistence ancestor /home/alice"
      "persistence ancestor /home/alice owner"
      "persistence ancestor /home/alice mode"
      "persistence /home/alice/.gnupg"
    ];
  }
  {
    name = "a directory below a persisted directory is bound after it";
    outcome =
      (step_record (
        step_named "persistence /home/alice/.local/share/mpd" {
          preferences."desktop.alice" = [
            (home_persistence
              [
                ".local/share"
                ".local/share/mpd"
              ]
              [ ]
            )
          ];
        }
      )).predecessors;
    expectation = [
      "root"
      "persistence /home/alice/.local/share/mpd directory"
      "persistence ancestor /home mode"
      "persistence ancestor /home/alice mode"
      "persistence ancestor /home/alice/.local mode"
      "persistence ancestor /home/alice/.local/share mode"
      "persistence /home/alice/.local/share"
    ];
  }
  {
    name =
      "an account owns its home, the directories above its persisted paths"
      + " and those paths, in the root and in the location, after the"
      + " activation";
    outcome = map step_record (start_steps {
      preferences = alice_preferences;
    });
    expectation = [
      {
        name = "persistence owner alice";
        predecessors = [ "activation" ];
        program = "/coreutils/bin/chown";
        arguments = [
          "--no-dereference"
          "alice:"
          "/home/alice"
          "/home/alice/.config"
          "/home/alice/.config/sops"
          "/home/alice/.config/sops/age"
          "/home/alice/.gnupg"
          "/home/alice/.config/sops/age/keys.txt"
          "/persist/home/alice"
          "/persist/home/alice/.config"
          "/persist/home/alice/.config/sops"
          "/persist/home/alice/.config/sops/age"
          "/persist/home/alice/.gnupg"
          "/persist/home/alice/.config/sops/age/keys.txt"
        ];
      }
    ];
  }
  {
    name = "a location on the root names every path of an owner once";
    outcome =
      (head (
        map step_record (start_steps {
          preferences."desktop.alice" = [ (home_persistence [ ".gnupg" ] [ ]) ];
          partition_file_systems."system.data".mount_point = "/";
        })
      )).arguments;
    expectation = [
      "--no-dereference"
      "alice:"
      "/home/alice"
      "/home/alice/.gnupg"
    ];
  }
  {
    name = "every account that persists a path owns it, and no other account";
    outcome = map (step: step.name) (start_steps {
      preferences = {
        "desktop.alice" = [ key_home ];
        "desktop.bob" = [ (home_persistence [ ] [ ]) ];
        "desktop.carol" = [ (home_persistence [ "Music" ] [ ]) ];
      };
    });
    expectation = [
      "persistence owner alice"
      "persistence owner carol"
    ];
  }
  {
    name = "a role with an entry of its own persists the paths of the account it serves";
    outcome =
      (step_named "persistence home alice" {
        preferences."desktop.alice.brave" = [ key_home ];
      }).name;
    expectation = "persistence home alice";
  }
  {
    name = "a persistence without paths of a home leaves the hierarchy alone";
    outcome = receiver_keys {
      directories = [ persisted_directory ];
      preferences."desktop.bob" = [ (home_persistence [ ] [ ]) ];
    };
    expectation = [ "flavors.(flavor).startup.initramfs" ];
  }
  {
    name = "a directory another port hands the persistence is bound like its own";
    outcome = step_names {
      directories = [ ];
      received = [ { directories = [ persisted_directory ]; } ];
    };
    expectation = [
      "persistence /var/lib directory"
      "persistence ancestor /var"
      "persistence ancestor /var owner"
      "persistence ancestor /var mode"
      "persistence /var/lib"
    ];
  }
  {
    name = "a directory of the machine that names its owner belongs to that account";
    outcome = map step_record (start_steps {
      directories = [ checkout_directory ];
    });
    expectation = [
      {
        name = "persistence owner dave";
        predecessors = [ "activation" ];
        program = "/coreutils/bin/chown";
        arguments = [
          "--no-dereference"
          "dave:"
          "/home/dave"
          "/home/dave/.local"
          "/home/dave/.local/src"
          "/persist/home/dave"
          "/persist/home/dave/.local"
          "/persist/home/dave/.local/src"
        ];
      }
    ];
  }
  {
    name = "the installation of the persistence creates every directory below its location";
    outcome =
      let
        result = outcome {
          directories = [ persisted_directory ];
          files = [ persisted_file ];
        };
        inherit (result.interface.installation) creation;
      in
      map (pattern: builtins.match pattern creation != null) [
        ".*install --directory --mode=0700 \"[$]root\"'?/persist/var/lib'?.*"
        ".*install --directory --mode=0755 \"[$]root\"'?/persist/etc'?.*"
      ];
    expectation = [
      true
      true
    ];
  }
]
