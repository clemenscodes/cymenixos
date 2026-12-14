{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatMap
    elemAt
    filter
    head
    length
    ;
  inherit (cymenixos.packages.lib) splitString;
  persistence_offer = value: {
    path = [ "provider" ];
    entry_names = { };
    inherit value;
  };
  home_offers =
    preferences:
    let
      key_offers =
        key:
        let
          names = splitString "." key;
          home_offer = value: {
            path = names;
            entry_names = {
              flavor = elemAt names 0;
              user = elemAt names 1;
            };
            inherit value;
          };
        in
        map home_offer preferences.${key};
    in
    concatMap key_offers (attrNames preferences);
  ports = {
    system.storage.persistence = {
      key = "system.storage.persistence";
      dependencies = { };
    };
    flavors = {
      startup.initramfs.key = "flavors.(flavor).startup.initramfs";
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
    directory.mode = "0755";
  };
  file_system = {
    mount_point = "/persist";
    mount_stage = "initramfs";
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
        inherit partition_file_systems volume_file_systems;
        realizations = {
          persistence = map persistence_offer received;
          home = home_offers preferences;
        };
      };
    };
  early_phases =
    arguments: (head (outcome arguments).interface.realization.early).phases;
  persistence_invocations = arguments: (early_phases arguments).persistence;
  home_persistence = directories: files: {
    persistence = { inherit directories files; };
  };
  key_path = "/home/alice/.config/sops/age/keys.txt";
  key_home = home_persistence [ ".gnupg" ] [ ".config/sops/age/keys.txt" ];
  alice_preferences."desktop.alice" = [ key_home ];
  offered_channels =
    arguments:
    let
      inherit ((outcome arguments).interface) realization;
      channel_presence = channel: realization.${channel} != [ ];
    in
    filter channel_presence bind_mount.realizations;
  start_invocations =
    arguments: (head (outcome arguments).interface.realization.root).phases.start;
  argument_texts = invocation: map (argument: argument.text) invocation.arguments;
  invocation_record = invocation: {
    inherit (invocation) program;
    arguments = argument_texts invocation;
  };
  invocation_line =
    invocation:
    let
      texts = argument_texts invocation;
    in
    "${baseNameOf invocation.program} ${elemAt texts (length texts - 1)}";
  persistence_lines =
    arguments: map invocation_line (persistence_invocations arguments);
  first_line = arguments: head (persistence_lines arguments);
  ancestor_lines = path: [
    "mkdir /mnt-root${path}"
    "chown /mnt-root${path}"
    "chmod /mnt-root${path}"
  ];
  error_place = entry: { inherit (entry) variant path; };
in
[
  {
    name =
      "a bind_mount belongs to the persistence and offers the channels early,"
      + " root and probes of linux";
    outcome = {
      port = bind_mount.port.key;
      inherit (bind_mount) name realizations kernel_interfaces;
    };
    expectation = {
      port = "system.storage.persistence";
      name = "bind_mount";
      realizations = [
        "early"
        "root"
        "probes"
      ];
      kernel_interfaces = [ "linux" ];
    };
  }
  {
    name = "a persistence without directories and files yields no invocation";
    outcome = persistence_invocations { };
    expectation = [ ];
  }
  {
    name =
      "a directory is created in the location, its ancestor in the root takes its owner and"
      + " mode from the location, and the directory is bound into the root";
    outcome = map invocation_record (persistence_invocations {
      directories = [ persisted_directory ];
    });
    expectation = [
      {
        program = "/coreutils/bin/install";
        arguments = [
          "--directory"
          "--mode=0700"
          "/mnt-root/persist/var/lib"
        ];
      }
      {
        program = "/coreutils/bin/mkdir";
        arguments = [
          "--parents"
          "/mnt-root/var"
        ];
      }
      {
        program = "/coreutils/bin/chown";
        arguments = [
          "--reference=/mnt-root/persist/var"
          "/mnt-root/var"
        ];
      }
      {
        program = "/coreutils/bin/chmod";
        arguments = [
          "--reference=/mnt-root/persist/var"
          "/mnt-root/var"
        ];
      }
      {
        program = "/util-linux/bin/mount";
        arguments = [
          "--bind"
          "--mkdir"
          "/mnt-root/persist/var/lib"
          "/mnt-root/var/lib"
        ];
      }
    ];
  }
  {
    name = "a file is touched in the location and in the root, then bound";
    outcome = map invocation_record (persistence_invocations {
      files = [ persisted_file ];
    });
    expectation = [
      {
        program = "/coreutils/bin/install";
        arguments = [
          "--directory"
          "--mode=0755"
          "/mnt-root/persist/etc"
        ];
      }
      {
        program = "/coreutils/bin/mkdir";
        arguments = [
          "--parents"
          "/mnt-root/etc"
        ];
      }
      {
        program = "/coreutils/bin/chown";
        arguments = [
          "--reference=/mnt-root/persist/etc"
          "/mnt-root/etc"
        ];
      }
      {
        program = "/coreutils/bin/chmod";
        arguments = [
          "--reference=/mnt-root/persist/etc"
          "/mnt-root/etc"
        ];
      }
      {
        program = "/coreutils/bin/touch";
        arguments = [
          "/mnt-root/persist/etc/machine-id"
          "/mnt-root/etc/machine-id"
        ];
      }
      {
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
    name = "two persisted paths below one ancestor share its invocations";
    outcome = persistence_lines {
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
      "install /mnt-root/persist/var/lib"
      "install /mnt-root/persist/var/log"
    ]
    ++ ancestor_lines "/var"
    ++ [
      "mount /mnt-root/var/lib"
      "mount /mnt-root/var/log"
    ];
  }
  {
    name = "a location on the root joins its paths without a second slash";
    outcome = first_line {
      directories = [ persisted_directory ];
      partition_file_systems."system.data".mount_point = "/";
    };
    expectation = "install /mnt-root/var/lib";
  }
  {
    name = "a subvolume of the file system locates the persistence by its mount";
    outcome = first_line {
      location = partition_location // {
        subvolume = "keep";
      };
      directories = [ persisted_directory ];
    };
    expectation = "install /mnt-root/keep/var/lib";
  }
  {
    name = "a volume locates the persistence in the file system of the volume";
    outcome = first_line {
      location = partition_location // {
        volume = "home";
      };
      directories = [ persisted_directory ];
      partition_file_systems = { };
      volume_file_systems."system.data.home" = {
        mount_point = "/home";
        mount_stage = "initramfs";
      };
    };
    expectation = "install /mnt-root/home/var/lib";
  }
  {
    name = "every invocation of the persistence reaches the initramfs, beside its probe";
    outcome = offered_channels {
      directories = [ persisted_directory ];
    };
    expectation = [
      "early"
      "probes"
    ];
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
            mount_stage = "start";
          };
          directories = [ persisted_directory ];
        };
      in
      {
        errors = map error_place result.errors;
        early = result.interface.realization.early or [ ];
      };
    expectation = {
      errors = [
        {
          variant = "type_mismatch";
          path = [ "location" ];
        }
      ];
      early = [ ];
    };
  }
  {
    name =
      "a location on the root binds in the initramfs whatever the mount stage of its file"
      + " system";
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
        early = result.interface.realization.early or [ ];
      };
    expectation = {
      errors = [
        {
          variant = "type_mismatch";
          path = [ "location" ];
        }
      ];
      early = [ ];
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
        early = result.interface.realization.early or [ ];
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
      early = [ ];
    };
  }
  {
    name = "the home of an account is created in the location as its own";
    outcome = invocation_record (
      head (persistence_invocations {
        preferences = alice_preferences;
      })
    );
    expectation = {
      program = "/coreutils/bin/install";
      arguments = [
        "--directory"
        "--mode=0700"
        "/mnt-root/persist/home/alice"
      ];
    };
  }
  {
    name = "the paths of a home are kept beside the paths of the machine";
    outcome = persistence_lines {
      directories = [ persisted_directory ];
      preferences = alice_preferences;
    };
    expectation = [
      "install /mnt-root/persist/home/alice"
      "install /mnt-root/persist/var/lib"
      "install /mnt-root/persist/home/alice/.gnupg"
      "install /mnt-root/persist/home/alice/.config/sops/age"
    ]
    ++ concatMap ancestor_lines [
      "/var"
      "/home"
      "/home/alice"
      "/home/alice/.config"
      "/home/alice/.config/sops"
      "/home/alice/.config/sops/age"
    ]
    ++ [
      "mount /mnt-root/var/lib"
      "mount /mnt-root/home/alice/.gnupg"
      "touch /mnt-root${key_path}"
      "mount /mnt-root${key_path}"
    ];
  }
  {
    name = "a path that one account persists in two flavors is bound once";
    outcome = persistence_lines {
      preferences = {
        "desktop.alice" = [ (home_persistence [ ".gnupg" ] [ ]) ];
        "gaming.alice" = [ (home_persistence [ ".gnupg" ] [ ]) ];
      };
    };
    expectation = [
      "install /mnt-root/persist/home/alice"
      "install /mnt-root/persist/home/alice/.gnupg"
    ]
    ++ ancestor_lines "/home"
    ++ ancestor_lines "/home/alice"
    ++ [ "mount /mnt-root/home/alice/.gnupg" ];
  }
  {
    name = "a directory below a persisted directory is bound after it";
    outcome =
      let
        lines = persistence_lines {
          preferences."desktop.alice" = [
            (home_persistence
              [
                ".local/share/mpd"
                ".local/share"
              ]
              [ ]
            )
          ];
        };
      in
      filter (line: builtins.match "mount .*" line != null) lines;
    expectation = [
      "mount /mnt-root/home/alice/.local/share"
      "mount /mnt-root/home/alice/.local/share/mpd"
    ];
  }
  {
    name =
      "an account owns its home, the directories above its persisted paths"
      + " and those paths, in the root and in the location, at the start"
      + " of the activation";
    outcome = map invocation_record (start_invocations {
      preferences = alice_preferences;
    });
    expectation = [
      {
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
    outcome = argument_texts (
      head (start_invocations {
        preferences."desktop.alice" = [ (home_persistence [ ".gnupg" ] [ ]) ];
        partition_file_systems."system.data".mount_point = "/";
      })
    );
    expectation = [
      "--no-dereference"
      "alice:"
      "/home/alice"
      "/home/alice/.gnupg"
    ];
  }
  {
    name = "every account that persists a path owns it, and no other account";
    outcome =
      map (invocation: elemAt (argument_texts invocation) 1)
        (start_invocations {
          preferences = {
            "desktop.alice" = [ key_home ];
            "desktop.bob" = [ (home_persistence [ ] [ ]) ];
            "desktop.carol" = [ (home_persistence [ "Music" ] [ ]) ];
          };
        });
    expectation = [
      "alice:"
      "carol:"
    ];
  }
  {
    name = "a role with an entry of its own persists the paths of the account it serves";
    outcome = first_line {
      preferences."desktop.alice.brave" = [ key_home ];
    };
    expectation = "install /mnt-root/persist/home/alice";
  }
  {
    name = "a persistence without paths of a home leaves the root alone";
    outcome = offered_channels {
      directories = [ persisted_directory ];
      preferences."desktop.bob" = [ (home_persistence [ ] [ ]) ];
    };
    expectation = [
      "early"
      "probes"
    ];
  }
  {
    name = "a directory another port hands the persistence is bound like its own";
    outcome = persistence_lines {
      directories = [ ];
      received = [ { directories = [ persisted_directory ]; } ];
    };
    expectation = [
      "install /mnt-root/persist/var/lib"
    ]
    ++ ancestor_lines "/var"
    ++ [ "mount /mnt-root/var/lib" ];
  }
  {
    name = "a directory of the machine that names its owner belongs to that account";
    outcome = map invocation_record (start_invocations {
      directories = [ checkout_directory ];
    });
    expectation = [
      {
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
