{
  core,
  platform,
}:
let
  inherit (builtins)
    all
    attrNames
    attrValues
    concatLists
    concatMap
    concatStringsSep
    elem
    elemAt
    filter
    head
    length
    lessThan
    match
    removeAttrs
    sort
    substring
    ;
  inherit (platform.packages.lib) hasInfix;
  generation_pattern = "/nix/store/[a-z0-9]+-generation";
  activation_pattern = "init=${generation_pattern}/flavors/console/activation";
  flavor = kernel_adapter: {
    startup = {
      kernel.adapter = kernel_adapter;
      initramfs.adapter = "cpio";
      init.adapter = "runit";
    };
    base = {
      userland.adapter = "busybox";
      logging.adapter = "svlogd";
    };
    security.authentication.stack.adapter = "linux_pam";
    security.secrets.adapter = [ "age" ];
    session.login = {
      adapter = "agetty";
      adapters.agetty.terminals = [ "ttyS0" ];
    };
    identity.host_name = {
      adapter = "linux";
      name = "cymenixos";
    };
    virtualization.hardware.adapter = [ "qemu" ];
  };
  system = {
    platform.adapter = "linux";
    users.adapter = "account_database";
    hardware = {
      disks.system.serial = "cymenixos-system";
      firmware.platform.adapter = "libreboot";
      processor.adapter = "amd";
    };
    startup.bootloader = {
      adapter = "grub_libreboot";
      menu.timeout = 1;
    };
    storage = {
      adapter = "linux";
      root = {
        pool = "system";
        partition = "root";
      };
      pools.system = {
        adapter = "gpt";
        disks = [ "system" ];
        partitions.root = {
          position = 1;
          filesystem.adapter = "ext4";
        };
      };
      disks.adapter = "image";
    };
  };
  machine = platform.machine {
    inherit system;
    flavors = {
      default_flavor = "console";
      console = flavor "linux";
    };
  };
  two_flavors = platform.machine {
    inherit system;
    flavors = {
      default_flavor = "gaming";
      desktop = flavor "linux";
      gaming = flavor "linux";
    };
  };
  init_parameter = elemAt machine.flavors.console.parameters 2;
  role_configuration = {
    system = system // {
      users = {
        adapter = "account_database";
        accounts = {
          alice = { };
          bob = { };
        };
      };
    };
    flavors = {
      default_flavor = "console";
      console = flavor "linux" // {
        applications.terminal.adapter = [ "kitty" ];
      };
    };
    preferences.alice = {
      applications.terminal.adapters.kitty.shell = "zsh";
      session.shell.adapter = "zsh";
    };
  };
  role_machine = platform.machine role_configuration;
  unplatformed_machine = platform.machine {
    system = removeAttrs system [ "platform" ];
    flavors = {
      default_flavor = "console";
      console = flavor "linux";
    };
  };
  account_outcome =
    configuration:
    platform.account {
      machine = role_configuration;
      inherit configuration;
    };
  alice_authority = core.authority.account "alice";
  generation_path = generation: "${generation}";
  machine_home_path = generation_path role_machine.homes.console.alice.generation;
  service_flavor =
    let
      base_flavor = flavor "linux";
    in
    base_flavor
    // {
      session = base_flavor.session // {
        account_services.adapter = "runit";
      };
    };
  service_machine = platform.machine {
    system = system // {
      users = {
        adapter = "account_database";
        accounts = {
          alice = { };
          bob = { };
        };
      };
      storage = system.storage // {
        persistence = {
          adapter = "bind_mount";
          location = {
            pool = "system";
            partition = "root";
          };
        };
      };
    };
    flavors = {
      default_flavor = "desktop";
      desktop = service_flavor;
      gaming = service_flavor // {
        applications = {
          remote.shell.adapter = [ "openssh" ];
          keys.agent.adapter = [ "openssh" ];
        };
      };
    };
    preferences.alice.applications.keys.agent.adapter = [ "gnupg" ];
  };
  realization_value =
    outcome: path: channel:
    head outcome.filled_realizations.${concatStringsSep "." path}.${channel};
  service_realization = realization_value service_machine.outcome;
  persistence_path = [
    "system"
    "storage"
    "persistence"
  ];
  persistence_realization = service_realization persistence_path;
  argument_texts = invocation: map (argument: argument.text) invocation.arguments;
  kept_home_paths =
    let
      inherit (persistence_realization "early") phases;
      invocation_list_presence = phase: phase == [ ] || (head phase) ? program;
      invocations = concatLists (filter invocation_list_presence (attrValues phases));
      bind_path =
        invocation:
        let
          texts = argument_texts invocation;
          bind_presence = elem "--bind" texts;
          path_match = match "/mnt-root(/home/.*)" (elemAt texts (length texts - 1));
        in
        if bind_presence && path_match != null then path_match else [ ];
    in
    sort lessThan (concatMap bind_path invocations);
  ownership_invocations = (persistence_realization "root").phases.start;
  account_definition_paths =
    flavor_name:
    let
      account_services_path = [
        "flavors"
        flavor_name
        "session"
        "account_services"
      ];
      account_services_record = service_realization account_services_path "root";
      file_path = file: file.path;
      file_paths = map file_path account_services_record.configuration_files;
      account_presence = path: match "/etc/account-services/account/.*" path != null;
    in
    filter account_presence file_paths;
  entry_path = entry: entry.path;
  alice_path = path: match "/home/alice/.*" path != null;
  users_path = [
    "system"
    "users"
  ];
  users_realization =
    role_machine.outcome.filled_realizations.${concatStringsSep "." users_path}.root;
  account_records = (head users_realization.entries.console).accounts;
  login_shell =
    name:
    let
      name_presence = account: account.name == name;
    in
    (head (filter name_presence account_records)).shell;
  home_paths =
    user_name: map entry_path role_machine.homes.console.${user_name}.entries;
in
[
  {
    name = "a machine of the platform Linux assembles without errors";
    outcome = map core.error.description machine.errors;
    expectation = [ ];
  }
  {
    name =
      "the boot entry of a flavor states the parameters of its "
      + "hardware and the init of its activation";
    outcome = map (
      parameter: substring 0 5 parameter
    ) machine.flavors.console.parameters;
    expectation = [
      "print"
      "conso"
      "init="
    ];
  }
  {
    name =
      "the init of a flavor is the activation of that flavor "
      + "inside the generation of the machine";
    outcome = match activation_pattern init_parameter != null;
    expectation = true;
  }
  {
    name = "the GRUB menu of Libreboot keeps the graphics mode of the payload";
    outcome =
      let
        inherit (machine.bootloader.menu) entry_template;
      in
      match ".*set gfxpayload=keep.*" entry_template != null;
    expectation = true;
  }
  {
    name =
      "the image of the system in memory names the host name it announces and the file of"
      + " its host key, so a deployment finds it and knows the key it seeds";
    outcome = {
      host_name = machine.generation.memory_image.entries."host-name".text;
      host_key_path = machine.generation.memory_image.entries."host-key-path".text;
    };
    expectation = {
      host_name = "cymenixos.local";
      host_key_path = "/etc/ssh/ssh_host_ed25519_key";
    };
  }
  {
    name = "a machine without a platform has no generation, at system.platform";
    outcome = map (machine_error: machine_error.path) unplatformed_machine.errors;
    expectation = [
      [
        "system"
        "platform"
      ]
    ];
  }
  {
    name = "the default flavor comes first, the others follow";
    outcome = two_flavors.flavor_order;
    expectation = [
      "gaming"
      "desktop"
    ];
  }
  {
    name = "a root partition is found by its identifier";
    outcome = [
      machine.outcome.interfaces."system.storage.pools.system.partitions.root.filesystem".device
    ];
    expectation = [
      "PARTUUID=${
        platform.cymenixos.tree.families."system/storage/pools/disk_identifiers".partition
          {
            serial = "cymenixos-system";
            pool = "system";
            partition = "root";
          }
      }"
    ];
  }
  {
    name = "a flavor without its init misses a node";
    outcome =
      map (machine_error: { inherit (machine_error) variant path; })
        (platform.machine {
          inherit system;
          flavors = {
            default_flavor = "console";
            console = removeAttrs (flavor "linux") [ "startup" ] // {
              startup = removeAttrs (flavor "linux").startup [ "init" ];
            };
          };
        }).errors;
    expectation = [
      {
        variant = "node_absence";
        path = [
          "flavors"
          "console"
          "startup"
          "init"
        ];
      }
    ];
  }
  {
    name =
      "a flavor without an init, to which the users hand their accounts, is an error that "
      + "names the users";
    outcome =
      let
        stated_errors =
          (platform.machine {
            inherit system;
            flavors = {
              default_flavor = "rescue";
              rescue = { };
              console = flavor "linux";
            };
          }).errors;
      in
      builtins.any (
        stated_error:
        stated_error.path == [
          "system"
          "users"
          "realization"
          "root"
        ]
      ) stated_errors;
    expectation = true;
  }
  {
    name = "an adapter the port does not have is an adapter absence";
    outcome =
      map (machine_error: machine_error.variant)
        (platform.machine {
          inherit system;
          flavors = {
            default_flavor = "console";
            console = flavor "hurd";
          };
        }).errors;
    expectation = [ "adapter_absence" ];
  }
  {
    name = "a machine with the roles of its users assembles without errors";
    outcome = map core.error.description role_machine.errors;
    expectation = [ ];
  }
  {
    name =
      "every flavor has the home of every user, with or without an "
      + "entry, and its paths live below that home";
    outcome = {
      alice = all alice_path (home_paths "alice");
      kitty = elem "/home/alice/.config/kitty/kitty.conf" (home_paths "alice");
      bob = home_paths "bob";
    };
    expectation = {
      alice = true;
      kitty = true;
      bob = [
        "/home/bob/.local/state/cymenixos/profile"
        "/home/bob/.config/kitty/kitty.conf"
      ];
    };
  }
  {
    name = "the manifest of a flavor records the home of every user";
    outcome = attrNames role_machine.manifests.console.homes;
    expectation = [
      "alice"
      "bob"
    ];
  }
  {
    name = "the manifest records every managed path of a home as its home states it";
    outcome =
      role_machine.manifests.console.homes.bob
      == role_machine.homes.console.bob.entries;
    expectation = true;
  }
  {
    name = "the manifest of a flavor without an authorization records no grant";
    outcome = role_machine.manifests.console.grants;
    expectation = [ ];
  }
  {
    name = "the entry of a user changes the home of that user alone";
    outcome =
      let
        kitty_source =
          user_name:
          let
            inherit (role_machine.homes.console.${user_name}) entries;
            kitty_path = "/home/${user_name}/.config/kitty/kitty.conf";
            kitty_presence = entry: entry.path == kitty_path;
          in
          (head (filter kitty_presence entries)).source;
      in
      kitty_source "alice" == kitty_source "bob";
    expectation = false;
  }
  {
    name = "a configuration of alice that restates her entry builds the machine home";
    outcome =
      generation_path
        (account_outcome {
          authority = alice_authority;
          inherit (role_configuration) preferences;
        }).homes.console;
    expectation = machine_home_path;
  }
  {
    name = "a configuration of alice replaces her entry and builds a home of her own";
    outcome =
      let
        account_home =
          (account_outcome {
            authority = alice_authority;
            preferences.alice.applications.terminal.adapters.kitty.shell = "bash";
          }).homes.console;
      in
      generation_path account_home == machine_home_path;
    expectation = false;
  }
  {
    name = "a configuration of alice with the authority of the machine builds no home";
    outcome =
      map core.error.description
        (account_outcome {
          authority = core.authority.machine;
          preferences.alice = { };
        }).errors;
    expectation = [
      (
        "authority: expected the authority of an account, "
        + "found the authority machine"
      )
    ];
  }
  {
    name = "an error of the machine with her entry is an error of her configuration";
    outcome =
      map (error: error.variant)
        (account_outcome {
          authority = alice_authority;
          preferences.alice.applications.terminal.adapter = [ "zed" ];
        }).errors;
    expectation = [ "adapter_absence" ];
  }
  {
    name =
      "a machine whose users keep paths and run services of their roles"
      + " assembles without errors";
    outcome = map core.error.description service_machine.errors;
    expectation = [ ];
  }
  {
    name =
      "the persistence keeps every path the roles of every user name in"
      + " every flavor";
    outcome = kept_home_paths;
    expectation = [
      "/home/alice/.gnupg"
      "/home/alice/.ssh"
      "/home/bob/.ssh"
    ];
  }
  {
    name = "every user owns the paths it keeps, and no path of another user";
    outcome = map argument_texts ownership_invocations;
    expectation = [
      [
        "--no-dereference"
        "alice:"
        "/home/alice"
        "/home/alice/.gnupg"
        "/home/alice/.ssh"
      ]
      [
        "--no-dereference"
        "bob:"
        "/home/bob"
        "/home/bob/.ssh"
      ]
    ];
  }
  {
    name =
      "the account services of a flavor define the services of exactly the"
      + " users whose roles in that flavor name any";
    outcome = {
      desktop = account_definition_paths "desktop";
      gaming = account_definition_paths "gaming";
    };
    expectation = {
      desktop = [ "/etc/account-services/account/alice" ];
      gaming = [
        "/etc/account-services/account/alice"
        "/etc/account-services/account/bob"
      ];
    };
  }
  {
    name =
      "the shell role of a user is the login shell of the account, "
      + "and an account without one keeps the shell of the userland of its flavor";
    outcome = {
      alice = match ".*/bin/zsh" (login_shell "alice") != null;
      bob = match ".*/bin/sh" (login_shell "bob") != null;
    };
    expectation = {
      alice = true;
      bob = true;
    };
  }
  {
    name = "the reference of a machine names the adapter of its kernel";
    outcome =
      let
        kernel_presence = node: node.key == "flavors.(flavor).startup.kernel";
        kernel = head (filter kernel_presence machine.reference);
        instance_adapter = instance: instance.adapter;
      in
      map instance_adapter kernel.instances;
    expectation = [ "linux" ];
  }
  {
    name = "the page of the offer names every port of the tree";
    outcome = hasInfix "flavors.(flavor).startup.kernel" platform.offer_page.text;
    expectation = true;
  }
  {
    name = "the reference of a machine leaves out every node the machine does not use";
    outcome =
      let
        containers_presence =
          node: node.key == "flavors.(flavor).virtualization.containers.(engine)";
      in
      filter containers_presence machine.reference;
    expectation = [ ];
  }
  {
    name = "the reference of the tree names the package of a setting by its name";
    outcome =
      let
        offer = platform.cymenixos.linux.printable_value (
          core.module_system.reference.offer platform.cymenixos.tree
        );
        containers_presence =
          node: node.key == "flavors.(flavor).virtualization.containers.(engine)";
        containers = head (filter containers_presence offer);
        podman_presence = record: record.name == "podman";
        podman = head (filter podman_presence containers.adapters);
        package_presence = record: record.path == [ "package" ];
        package = head (filter package_presence podman.settings);
      in
      match "podman-[0-9.]+" package.default != null;
    expectation = true;
  }
  {
    name = "every port and every adapter of the tree has the text of its README";
    outcome =
      let
        offer = core.module_system.reference.offer platform.cymenixos.tree;
        port_presence = node: node.variant == "port";
        text_absence = value: value.description == null || value.description == "";
        adapter_absences =
          node:
          let
            absent_adapters = filter text_absence node.adapters;
            adapter_text = adapter: "${node.key} ${adapter.name}";
          in
          map adapter_text absent_adapters;
        port_nodes = filter port_presence offer;
        node_key = node: node.key;
        absent_ports = map node_key (filter text_absence port_nodes);
      in
      absent_ports ++ concatMap adapter_absences port_nodes;
    expectation = [ ];
  }
]
