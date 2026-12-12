{ module_system }:
let
  inherit (builtins)
    attrNames
    attrValues
    elemAt
    filter
    head
    mapAttrs
    removeAttrs
    ;
  inherit (module_system)
    adapter
    cardinality
    contribution
    cost
    port
    presence
    structure
    type
    ;
  assembly = import ../. { inherit module_system; };
  fixture = import ../../../core/module_system/tree/tests/fixture {
    inherit module_system;
  };
  inherit (fixture) directory scope;
  machine_assembly =
    configuration:
    assembly {
      inherit (fixture) tree;
      inherit configuration;
      keys = [
        "system"
        "flavors"
      ];
    };
  machine = machine_assembly fixture.machine;
  menu_entries = "desktop:vmlinuz-6.18 gaming:cachyos-6.19";
  init_interface = flavor: machine.interfaces."flavors.${flavor}.startup.init";
  kernel_image = flavor: (init_interface flavor).kernel_image;
  editor_machine = machine_assembly (
    fixture.machine
    // {
      system = fixture.machine.system // fixture.editors.system;
    }
  );
  single_flavor = {
    default_flavor = "desktop";
    desktop.startup = {
      kernel.adapter = "linux";
      init.adapter = "runit";
    };
  };
  cycle_tree =
    let
      inherit (dependency_loop) ports;
      producer_port = port {
        adapters = cardinality.optional;
        adapter_cost = cost.activation;
        dependencies.consumer = type.adapter ports.consumer;
      };
      consumer_port = port {
        adapters = cardinality.optional;
        adapter_cost = cost.activation;
        dependencies.producer = type.adapter ports.producer;
      };
      dependency_loop = module_system.tree (scope {
        producer = directory producer_port {
          generator = directory (adapter {
            port = ports.producer;
            name = "generator";
            implementation = _: { };
          }) { };
        };
        consumer = directory consumer_port {
          reader = directory (adapter {
            port = ports.consumer;
            name = "reader";
            implementation = _: { };
          }) { };
        };
      });
    in
    dependency_loop;
  stray_tree =
    let
      inherit (stray) ports;
      stray = module_system.tree (scope {
        log =
          directory
            (port {
              adapters = cardinality.optional;
              adapter_cost = cost.activation;
            })
            {
              svlogd = directory (adapter {
                port = ports.log;
                name = "svlogd";
                implementation = _: {
                  contributions = [ (contribution ports.sink { line = "x"; }) ];
                };
              }) { };
            };
        sink =
          directory
            (port {
              adapters = cardinality.optional;
              adapter_cost = cost.activation;
              reception.structure = structure "sink contribution" {
                line = structure.field type.text { };
              };
            })
            {
              file = directory (adapter {
                port = ports.sink;
                name = "file";
                implementation = _: { };
              }) { };
            };
      });
    in
    stray;
  filling_tree =
    let
      inherit (filling) ports;
      sink_contribution = structure "sink contribution" {
        line = structure.field type.text { };
        level = structure.field type.text { default = "info"; };
      };
      filling = module_system.tree (scope {
        log =
          directory
            (port {
              adapters = cardinality.optional;
              adapter_cost = cost.activation;
            })
            {
              svlogd = directory (adapter {
                port = ports.log;
                name = "svlogd";
                receivers = [ ports.sink ];
                implementation = _: {
                  contributions = [ (contribution ports.sink { line = "x"; }) ];
                };
              }) { };
            };
        sink =
          directory
            (port {
              adapters = cardinality.optional;
              adapter_cost = cost.activation;
              reception.structure = sink_contribution;
              interface = structure "sink interface" {
                lines = structure.field (type.list sink_contribution) { };
              };
            })
            {
              file = directory (adapter {
                port = ports.sink;
                name = "file";
                implementation =
                  { contributions, ... }:
                  {
                    interface.lines = contributions;
                  };
              }) { };
            };
      });
    in
    filling;
  malformed_errors =
    port_outcome:
    let
      inherit (malformed) ports;
      malformed = module_system.tree (scope {
        source =
          directory
            (port {
              adapters = cardinality.optional;
              adapter_cost = cost.activation;
              interface = structure "source interface" {
                count = structure.field type.integer { };
              };
            })
            {
              fixed = directory (adapter {
                port = ports.source;
                name = "fixed";
                receivers = [ ports.sink ];
                implementation = _: port_outcome ports;
              }) { };
            };
        reader =
          directory
            (port {
              adapters = cardinality.optional;
              adapter_cost = cost.activation;
              dependencies.source = type.adapter ports.source;
              interface = structure "reader interface" {
                total = structure.field type.integer { };
              };
            })
            {
              adder = directory (adapter {
                port = ports.reader;
                name = "adder";
                implementation =
                  { dependencies, ... }:
                  {
                    interface.total = dependencies.source.count + 1;
                  };
              }) { };
            };
        sink =
          directory
            (port {
              adapters = cardinality.optional;
              adapter_cost = cost.activation;
              reception.structure = structure "sink contribution" {
                line = structure.field type.text { };
              };
              interface = structure "sink interface" {
                lines = structure.field (type.list type.text) { };
              };
            })
            {
              file = directory (adapter {
                port = ports.sink;
                name = "file";
                implementation =
                  { contributions, ... }:
                  {
                    interface.lines = map (stated: stated.line + "!") contributions;
                  };
              }) { };
            };
      });
      malformed_view = assembly_error: {
        inherit (assembly_error) variant path;
      };
    in
    map malformed_view
      (assembly {
        tree = malformed;
        configuration = {
          source.adapter = "fixed";
          reader.adapter = "adder";
          sink.adapter = "file";
        };
      }).errors;
  specification_tree =
    let
      inherit (specification) ports;
      sink_contribution =
        structure.specification
          (structure "sink contribution" {
            line = structure.field type.text { };
          })
          {
            errors =
              { value, path, ... }:
              if value.line == "" then
                [
                  (module_system.error.mismatch.type {
                    inherit path;
                    expectation = "a line with text";
                    finding = "an empty line";
                  })
                ]
              else
                [ ];
          };
      specification = module_system.tree (scope {
        log =
          directory
            (port {
              adapters = cardinality.optional;
              adapter_cost = cost.activation;
            })
            {
              svlogd = directory (adapter {
                port = ports.log;
                name = "svlogd";
                receivers = [ ports.sink ];
                implementation = _: {
                  contributions = [ (contribution ports.sink { line = ""; }) ];
                };
              }) { };
            };
        sink =
          directory
            (port {
              adapters = cardinality.optional;
              adapter_cost = cost.activation;
              reception.structure = sink_contribution;
            })
            {
              file = directory (adapter {
                port = ports.sink;
                name = "file";
                implementation = _: { };
              }) { };
            };
      });
    in
    specification;
  record_tree =
    let
      inherit (records) ports;
      contributor_path = record: record.path;
      records = module_system.tree (scope {
        log =
          directory
            (port {
              adapters = cardinality.optional;
              adapter_cost = cost.activation;
            })
            {
              svlogd = directory (adapter {
                port = ports.log;
                name = "svlogd";
                receivers = [ ports.sink ];
                implementation = _: {
                  contributions = [ (contribution ports.sink { line = "x"; }) ];
                };
              }) { };
            };
        sink =
          directory
            (port {
              adapters = cardinality.optional;
              adapter_cost = cost.activation;
              reception.structure = structure "sink contribution" {
                line = structure.field type.text { };
              };
              interface = structure "sink interface" {
                contributors = structure.field (type.list (type.list type.text)) { };
              };
            })
            {
              file = directory (adapter {
                port = ports.sink;
                name = "file";
                implementation =
                  { contribution_records, ... }:
                  {
                    interface.contributors = map contributor_path contribution_records;
                  };
              }) { };
            };
      });
    in
    records;
  refusal_tree =
    let
      inherit (refusal) ports;
      refusal = module_system.tree (scope {
        log =
          directory
            (port {
              adapters = cardinality.optional;
              adapter_cost = cost.activation;
            })
            {
              auditor = directory (adapter {
                port = ports.log;
                name = "auditor";
                implementation = _: {
                  errors = [
                    (module_system.error.absence.entry {
                      path = [ "target" ];
                      key = "log";
                      entry_name = "journal";
                    })
                  ];
                };
              }) { };
            };
      });
    in
    refusal;
  role_fixture = import ./fixture { inherit module_system; };
  role_machine = assembly {
    inherit (role_fixture) tree;
    configuration = role_fixture.machine;
    keys = [
      "system"
      "flavors"
      "preferences"
    ];
  };
  bound_terminal =
    user_name:
    let
      terminal_path = "flavors.desktop.applications.terminal";
    in
    role_machine.interfaces."preferences.${user_name}.${terminal_path}";
  desktop_interface = key: role_machine.interfaces."flavors.desktop.${key}";
  home_presence = record: record.receiver_path == [ "preferences" ];
  delivery_tree =
    let
      inherit (delivery) ports;
      source_port = port {
        adapters = cardinality.optional;
        adapter_cost = cost.activation;
        settings = structure "source" {
          flavor_name = structure.field type.text { };
        };
      };
      line_reception = structure "line" {
        line = structure.field type.text { };
      };
      delivery = module_system.tree (scope {
        system = scope {
          source = directory source_port {
            writer = directory (adapter {
              port = ports.system.source;
              name = "writer";
              receivers = [ ports.flavors.sink ];
              implementation =
                { node, ... }:
                {
                  contributions = [
                    (contribution ports.flavors.sink { line = "every flavor"; })
                    (contribution.addressed_contribution ports.flavors.sink {
                      flavor = node.flavor_name;
                    } { line = "one flavor"; })
                  ];
                };
            }) { };
          };
        };
        flavors =
          directory
            (port {
              adapters = cardinality.multiple "flavor";
              adapter_cost = cost.reboot;
              collection = structure "flavors" {
                default_flavor = structure.field type.entry { };
              };
            })
            {
              sink =
                directory
                  (port {
                    adapters = cardinality.optional;
                    adapter_cost = cost.activation;
                    reception.structure = line_reception;
                    reception.presence = presence.requirement;
                    interface = structure "sink interface" {
                      lines = structure.list_field type.text;
                    };
                  })
                  {
                    file = directory (adapter {
                      port = ports.flavors.sink;
                      name = "file";
                      implementation =
                        { contributions, ... }:
                        {
                          interface.lines = map (line: line.line) contributions;
                        };
                    }) { };
                  };
            };
      });
    in
    delivery;
  delivery_machine =
    flavor_name: flavors:
    assembly {
      tree = delivery_tree;
      configuration = {
        system.source = {
          adapter = "writer";
          inherit flavor_name;
        };
        inherit flavors;
      };
      keys = [
        "system"
        "flavors"
      ];
    };
  sink_flavors = {
    default_flavor = "desktop";
    desktop.sink.adapter = "file";
    gaming.sink.adapter = "file";
  };
  bare_gaming = sink_flavors // {
    gaming = { };
  };
  sink_lines =
    flavor:
    (delivery_machine "desktop" sink_flavors)
    .interfaces."flavors.${flavor}.sink".lines;
  editor_tree =
    let
      inherit (editors) ports;
      editors = module_system.tree (scope {
        system = scope {
          editors =
            directory
              (port {
                adapters = cardinality.multiple "editor";
                adapter_cost = cost.activation;
                collection = structure "editors" {
                  default_editor = structure.field type.entry { };
                };
                interface = structure "editor interface" {
                  command = structure.field type.text { };
                  desktop_entry = structure.field (type.option type.text) {
                    default = null;
                  };
                };
              })
              {
                zed = directory (adapter {
                  port = ports.system.editors;
                  name = "zed";
                  implementation = _: { interface.command = "zed"; };
                }) { };
              };
          git =
            directory
              (port {
                adapters = cardinality.optional;
                adapter_cost = cost.activation;
                dependencies.editors = type.collection ports.system.editors;
                interface = structure "git interface" {
                  editor_command = structure.field type.text { };
                };
              })
              {
                git = directory (adapter {
                  port = ports.system.git;
                  name = "git";
                  implementation =
                    { dependencies, ... }:
                    let
                      inherit (dependencies) editors;
                      editor_name = editors.settings.default_editor;
                      default_editor = editors.interfaces.${editor_name};
                    in
                    {
                      interface.editor_command = default_editor.command;
                    };
                }) { };
              };
        };
      });
    in
    editors;
  shared_setting_tree = module_system.tree (scope {
    system = scope {
      clock =
        directory
          (port {
            adapters = cardinality.optional;
            adapter_cost = cost.activation;
            settings = structure "clock" {
              package = structure.field type.text {
                default = "clock";
                cost = cost.reboot;
              };
            };
          })
          {
            chrony = directory (adapter {
              port = shared_setting_tree.ports.system.clock;
              name = "chrony";
              settings = structure "chrony" {
                package = structure.field type.text { default = "chrony"; };
              };
              implementation = _: { };
            }) { };
          };
    };
  });
  shared_setting_machine = assembly {
    tree = shared_setting_tree;
    configuration.system.clock.adapter = "chrony";
  };
  interface_machine = assembly {
    tree = editor_tree;
    configuration.system = {
      editors = {
        default_editor = "zed";
        zed.adapter = "zed";
      };
      git.adapter = "git";
    };
  };
  reception_cycle_tree =
    let
      inherit (reception_loop) ports;
      role_marker = module_system.marker "role";
      reception_loop = module_system.tree (scope {
        system = scope {
          users = directory (port {
            adapters = cardinality.optional;
            adapter_cost = cost.migration;
            settings = structure "users" {
              accounts = structure.field (type.map (structure "account" { })) {
                default = { };
              };
            };
          }) { };
        };
        flavors =
          directory
            (port {
              adapters = cardinality.multiple "flavor";
              adapter_cost = cost.reboot;
              collection = structure "flavors" {
                default_flavor = structure.field type.entry { };
              };
            })
            {
              terminal =
                directory
                  (port {
                    adapters = cardinality.optional;
                    adapter_cost = cost.activation;
                    markers = [ role_marker ];
                    dependencies.services = type.adapter ports.flavors.services;
                  })
                  {
                    kitty = directory (adapter {
                      port = ports.flavors.terminal;
                      name = "kitty";
                      receivers = [ ports.preferences ];
                      implementation = _: {
                        contributions = [
                          (contribution ports.preferences {
                            files = [ "kitty" ];
                          })
                        ];
                      };
                    }) { };
                  };
              services =
                directory
                  (port {
                    adapters = cardinality.optional;
                    adapter_cost = cost.activation;
                    dependencies.homes = type.reception ports.preferences;
                  })
                  {
                    runner = directory (adapter {
                      port = ports.flavors.services;
                      name = "runner";
                      implementation = _: { };
                    }) { };
                  };
            };
        preferences = directory (port {
          adapters = cardinality.multiple "user";
          adapter_cost = cost.activation;
          markers = [ role_marker ];
          admission = {
            port = ports.system.users;
            setting = "accounts";
          };
          binding = {
            port = ports.flavors;
            marker = role_marker;
          };
          reception.structure = structure "home" {
            files = structure.list_field type.text;
          };
        }) { };
      });
    in
    reception_loop;
  reception_cycle = assembly {
    tree = reception_cycle_tree;
    configuration = {
      system.users.accounts.alice = { };
      flavors = {
        default_flavor = "desktop";
        desktop = {
          terminal.adapter = "kitty";
          services.adapter = "runner";
        };
      };
    };
    keys = [
      "system"
      "flavors"
      "preferences"
    ];
  };
  bound_manifest_presence = entry: entry.adapter_name == "kitty";
  browser_tree =
    let
      inherit (browser_scope) ports;
      browsers_port = port {
        adapters = cardinality.list;
        adapter_cost = cost.activation;
        settings = structure "browsers" {
          default_browser = structure.field (type.option type.selection) {
            default = null;
          };
        };
        interface = structure "browser interface" {
          command = structure.field type.text { };
          default = structure.field type.boolean { };
        };
      };
      launcher_port = port {
        adapters = cardinality.optional;
        adapter_cost = cost.activation;
        dependencies.browsers = type.map (type.adapter ports.browsers);
        interface = structure "launcher interface" {
          commands = structure.field (type.map type.text) { };
          default_command = structure.field (type.option type.text) { };
        };
      };
      page = structure "page" {
        address = structure.field type.text { };
      };
      history_port = port {
        adapters = cardinality.optional;
        adapter_cost = cost.activation;
        reception.structure = page;
        interface = structure "history interface" {
          pages = structure.field (type.map (type.list page)) { };
        };
      };
      browser =
        name:
        adapter {
          port = ports.browsers;
          inherit name;
          receivers = [ ports.history ];
          implementation =
            { node, ... }:
            {
              interface = {
                command = name;
                default = node.default_browser == name;
              };
              contributions = [ (contribution ports.history { address = name; }) ];
            };
        };
      command = browser_interface: browser_interface.command;
      default_presence = browser_interface: browser_interface.default;
      browser_scope = module_system.tree (scope {
        browsers = directory browsers_port {
          brave = directory (browser "brave") { };
          firefox = directory (browser "firefox") { };
        };
        history = directory history_port {
          journal = directory (adapter {
            port = ports.history;
            name = "journal";
            dependencies.pages = type.reception ports.history;
            implementation =
              { dependencies, ... }:
              {
                interface.pages = dependencies.pages;
              };
          }) { };
        };
        launcher = directory launcher_port {
          menu = directory (adapter {
            port = ports.launcher;
            name = "menu";
            implementation =
              { dependencies, ... }:
              let
                interfaces = attrValues dependencies.browsers;
                defaults = filter default_presence interfaces;
              in
              {
                interface = {
                  commands = mapAttrs (_: command) dependencies.browsers;
                  default_command = if defaults == [ ] then null else command (head defaults);
                };
              };
          }) { };
        };
      });
    in
    browser_scope;
  browser_assembly = assembly {
    tree = browser_tree;
    configuration = {
      browsers = {
        adapter = [
          "brave"
          "firefox"
        ];
        default_browser = "brave";
      };
      launcher.adapter = "menu";
      history.adapter = "journal";
    };
  };
  recursive = import ../../../core/module_system/recursion/tests/fixture {
    inherit module_system;
  };
  recursive_assembly =
    configuration:
    assembly {
      inherit (recursive) tree;
      inherit configuration;
      keys = [ "system" ];
    };
  recursive_machine = recursive_assembly recursive.machine;
  recursive_descriptions =
    configuration:
    map module_system.error.description (recursive_assembly configuration).errors;
  disk_text = "system.storage.pools.system.partitions.disk";
  depth_texts = {
    first = "${disk_text}.subpool.volumes.vault";
    second = "${depth_texts.first}.subpool.volumes.root";
    third = "${depth_texts.second}.subpool.volumes.leaf";
    fourth = "${depth_texts.third}.subpool.volumes.tip";
  };
  depth_paths = {
    first = "system.disk.vault";
    second = "system.disk.vault.root";
    third = "system.disk.vault.root.leaf";
    fourth = "system.disk.vault.root.leaf.tip";
  };
  outer_root_text = "${disk_text}.subpool.volumes.root";
  subpool_interfaces = mapAttrs (
    _: text: recursive_machine.interfaces."${text}.subpool"
  ) (removeAttrs depth_texts [ "fourth" ]);
  depth_interfaces =
    suffix:
    mapAttrs (_: text: recursive_machine.interfaces."${text}${suffix}") depth_texts;
  enclosure_value = _: interface: interface.enclosure;
  enclosing_tree =
    let
      inherit (enclosing_scope) ports;
      bare_port =
        dependencies:
        port {
          adapters = cardinality.optional;
          adapter_cost = cost.activation;
          inherit dependencies;
        };
      bare_adapter =
        port: name:
        adapter {
          inherit port name;
          implementation = _: { };
        };
      enclosing_scope = module_system.tree (scope {
        outer =
          directory (bare_port { inner = type.option (type.adapter ports.outer.inner); })
            {
              container = directory (bare_adapter ports.outer "container") { };
              inner = directory (bare_port { enclosing = type.enclosing ports.outer; }) {
                content = directory (bare_adapter ports.outer.inner "content") { };
              };
            };
      });
    in
    enclosing_scope;
  leaf_machine = leaf: {
    system.storage.pools.system = {
      adapter = "gpt";
      partitions.disk = {
        adapter = "plain";
        subpool = {
          adapter = "lvm";
          volumes.vault = {
            adapter = "linear";
            subpool = {
              adapter = "lvm";
              volumes.root = {
                adapter = "linear";
                subpool = {
                  adapter = "lvm";
                  volumes = { inherit leaf; };
                };
              };
            };
          };
        };
      };
    };
  };
in
[
  {
    name =
      "a dependent reads a port of a list of adapters as a map by the names of the"
      + " adapters, and every adapter reads the settings of its port";
    outcome = {
      inherit (browser_assembly) errors;
      launcher = browser_assembly.interfaces.launcher;
    };
    expectation = {
      errors = [ ];
      launcher = {
        commands = {
          brave = "brave";
          firefox = "firefox";
        };
        default_command = "brave";
      };
    };
  }
  {
    name =
      "the contributions of the adapters of a port of a list reach a reception under the"
      + " entries of their places, never under the names of the adapters";
    outcome = browser_assembly.interfaces.history.pages;
    expectation."" = [
      { address = "brave"; }
      { address = "firefox"; }
    ];
  }
  {
    name = "the configuration of the fixture assembles without errors";
    outcome = machine.errors ++ editor_machine.errors;
    expectation = [ ];
  }
  {
    name = "a dependency of type map reads every entry the dependent lacks";
    outcome = machine.interfaces."system.startup.bootloader".menu;
    expectation = "timeout=3 default=desktop ${menu_entries}";
  }
  {
    name = "a dependency below a placeholder reads the node of the same entry";
    outcome = map kernel_image [
      "desktop"
      "gaming"
    ];
    expectation = [
      "vmlinuz-6.18"
      "cachyos-6.19"
    ];
  }
  {
    name = "a contribution of system reaches its receiver in every flavor";
    outcome =
      map (flavor: machine.interfaces."flavors.${flavor}.startup.init".programs)
        [
          "desktop"
          "gaming"
        ];
    expectation = [
      [ "grub-menu-writer" ]
      [ "grub-menu-writer" ]
    ];
  }
  {
    name = "an implementation receives the names of the entries on its path";
    outcome =
      map (flavor: machine.interfaces."flavors.${flavor}.startup.init".flavor)
        [
          "desktop"
          "gaming"
        ];
    expectation = [
      "desktop"
      "gaming"
    ];
  }
  {
    name = "an implementation receives the settings of its collection";
    outcome = {
      inherit (editor_machine.interfaces)
        "system.text.editors.neovim"
        "system.text.editors.zed"
        ;
    };
    expectation = {
      "system.text.editors.neovim" = {
        command = "neovim";
        default = true;
      };
      "system.text.editors.zed" = {
        command = "zed --wait";
        default = false;
      };
    };
  }
  {
    name =
      "the manifest records every node with an adapter, "
      + "its costs and the digest of its settings";
    outcome = map (entry: {
      inherit (entry)
        path
        adapter_name
        adapter_cost
        setting_costs
        ;
    }) machine.manifest;
    expectation = [
      {
        path = [
          "flavors"
          "desktop"
          "startup"
          "init"
        ];
        adapter_name = "runit";
        adapter_cost = "reboot";
        setting_costs = {
          port = { };
          adapter = { };
        };
      }
      {
        path = [
          "flavors"
          "desktop"
          "startup"
          "kernel"
        ];
        adapter_name = "linux";
        adapter_cost = "reboot";
        setting_costs = {
          port.version = "activation";
          adapter = { };
        };
      }
      {
        path = [
          "flavors"
          "gaming"
          "startup"
          "init"
        ];
        adapter_name = "runit";
        adapter_cost = "reboot";
        setting_costs = {
          port = { };
          adapter = { };
        };
      }
      {
        path = [
          "flavors"
          "gaming"
          "startup"
          "kernel"
        ];
        adapter_name = "cachyos";
        adapter_cost = "reboot";
        setting_costs = {
          port.version = "activation";
          adapter = { };
        };
      }
      {
        path = [
          "system"
          "startup"
          "bootloader"
        ];
        adapter_name = "grub";
        adapter_cost = "migration";
        setting_costs = {
          port.menu_timeout = "activation";
          adapter = { };
        };
      }
    ];
  }
  {
    name = "a change of the settings of its collection changes the digest of an entry";
    outcome =
      let
        editor_digests =
          default_editor:
          let
            editor_configuration = fixture.machine // {
              system = fixture.machine.system // {
                text.editors = fixture.editors.system.text.editors // {
                  inherit default_editor;
                };
              };
            };
            zed_entry = entry: entry.adapter_name == "zed";
            zed_entries = filter zed_entry (machine_assembly editor_configuration).manifest;
          in
          map (entry: entry.digest) zed_entries;
      in
      editor_digests "neovim" == editor_digests "zed";
    expectation = false;
  }
  {
    name = "a port without a collection keeps the digest of its settings alone";
    outcome =
      let
        bootloader_entry = entry: entry.adapter_name == "grub";
        bootloader_entries = filter bootloader_entry machine.manifest;
        digests = map (entry: entry.digest) bootloader_entries;
      in
      digests;
    expectation = [
      "95eddbc8b16effd30748f3da36c2ab5ffb0a834d895e56e1c08ea9ae13f61e26"
    ];
  }
  {
    name = "two nodes with the same settings have the same digest";
    outcome =
      let
        runit_entry = entry: entry.adapter_name == "runit";
        runit_entries = filter runit_entry machine.manifest;
        digests = map (entry: entry.digest) runit_entries;
      in
      elemAt digests 0 == elemAt digests 1;
    expectation = true;
  }
  {
    name = "a required node stated without an adapter is an adapter selection absence";
    outcome =
      (assembly {
        inherit (fixture) tree;
        configuration = {
          flavors = {
            default_flavor = "desktop";
            desktop.startup = {
              kernel = { };
              init.adapter = "runit";
            };
          };
        };
        keys = [
          "system"
          "flavors"
        ];
      }).errors;
    expectation = [
      {
        variant = "adapter_selection_absence";
        path = [
          "flavors"
          "desktop"
          "startup"
          "kernel"
          "adapter"
        ];
        key = "flavors.(flavor).startup.kernel";
      }
    ];
  }
  {
    name = "a bootloader reads a single flavor as a map of one entry";
    outcome =
      (machine_assembly {
        system.startup.bootloader.adapter = "grub";
        flavors = single_flavor;
      }).interfaces."system.startup.bootloader".menu;
    expectation = "timeout=5 default=desktop desktop:vmlinuz-6.18";
  }
  {
    name = "two nodes that depend on each other are a cycle";
    outcome =
      (assembly {
        tree = cycle_tree;
        configuration = {
          producer.adapter = "generator";
          consumer.adapter = "reader";
        };
      }).errors;
    expectation = [
      {
        variant = "cycle";
        paths = [
          [ "producer" ]
          [ "consumer" ]
        ];
      }
    ];
  }
  {
    name =
      "a contribution to a port that is not among the receivers of "
      + "its adapter is a receiver absence";
    outcome =
      (assembly {
        tree = stray_tree;
        configuration = {
          log.adapter = "svlogd";
          sink.adapter = "file";
        };
      }).errors;
    expectation = [
      {
        variant = "receiver_absence";
        path = [
          "log"
          "contributions"
          0
        ];
        key = "sink";
      }
    ];
  }
  {
    name = "a contribution reaches its receiver filled with its defaults";
    outcome =
      (assembly {
        tree = filling_tree;
        configuration = {
          log.adapter = "svlogd";
          sink.adapter = "file";
        };
      }).interfaces.sink.lines;
    expectation = [
      {
        line = "x";
        level = "info";
      }
    ];
  }
  {
    name = "a contribution that breaks a specification of its reception is an error at it";
    outcome =
      map
        (assembly_error: {
          inherit (assembly_error) variant path;
        })
        (assembly {
          tree = specification_tree;
          configuration = {
            log.adapter = "svlogd";
            sink.adapter = "file";
          };
        }).errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "log"
          "contributions"
          0
        ];
      }
    ];
  }
  {
    name = "an interface that breaks its structure reaches no dependent";
    outcome = malformed_errors (_: {
      interface.count = "three";
    });
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "source"
          "interface"
          "count"
        ];
      }
    ];
  }
  {
    name = "a contribution that is no contribution is a type mismatch that reaches no receiver";
    outcome = malformed_errors (_: {
      interface.count = 3;
      contributions = [ "line" ];
    });
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "source"
          "contributions"
          0
        ];
      }
    ];
  }
  {
    name = "a contribution that breaks its reception reaches no receiver";
    outcome = malformed_errors (ports: {
      interface.count = 3;
      contributions = [ (contribution ports.sink { line = 3; }) ];
    });
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "source"
          "contributions"
          0
          "line"
        ];
      }
    ];
  }
  {
    name = "a contribution without a receiver is a type mismatch at its receiver";
    outcome = malformed_errors (_: {
      interface.count = 3;
      contributions = [ { line = 3; } ];
    });
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "source"
          "contributions"
          0
          "receiver"
        ];
      }
    ];
  }
  {
    name = "a result of an implementation that is no set is a type mismatch";
    outcome = malformed_errors (_: "three");
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "source" ];
      }
    ];
  }
  {
    name = "an implementation receives the record of every contribution with its contributor";
    outcome =
      (assembly {
        tree = record_tree;
        configuration = {
          log.adapter = "svlogd";
          sink.adapter = "file";
        };
      }).interfaces.sink.contributors;
    expectation = [ [ "log" ] ];
  }
  {
    name = "the assembly returns the errors an implementation yields";
    outcome =
      (assembly {
        tree = refusal_tree;
        configuration.log.adapter = "auditor";
      }).errors;
    expectation = [
      {
        variant = "entry_absence";
        path = [
          "log"
          "target"
        ];
        key = "log";
        entry_name = "journal";
      }
    ];
  }
  {
    name = "a configuration error stops the assembly before any implementation";
    outcome =
      map (assembly_error: assembly_error.variant)
        (machine_assembly { flavors.default_flavor = "desktop"; }).errors;
    expectation = [ "entry_absence" ];
  }
  {
    name = "a required port is a presence that the fixture states";
    outcome = fixture.kernel_port.presence == presence.requirement;
    expectation = true;
  }
  {
    name = "an optional collection that the configuration lacks is nothing";
    outcome =
      let
        inherit (optional_tree) ports;
        factor_place = type.option (type.collection ports.factors);
        optional_texts = type.option (type.list type.text);
        optional_tree = module_system.tree (scope {
          policy =
            directory
              (port {
                adapters = cardinality.optional;
                adapter_cost = cost.activation;
                dependencies.factors = factor_place;
                interface = structure "policy interface" {
                  factor_names = structure.field optional_texts { };
                };
              })
              {
                auditor = directory (adapter {
                  port = ports.policy;
                  name = "auditor";
                  implementation =
                    { dependencies, ... }:
                    {
                      interface.factor_names =
                        if dependencies.factors == null then
                          null
                        else
                          attrNames dependencies.factors.entries;
                    };
                }) { };
              };
          factors = directory (port {
            adapters = cardinality.multiple "factor";
            adapter_cost = cost.activation;
          }) { };
        });
        factor_names =
          configuration:
          (assembly {
            tree = optional_tree;
            inherit configuration;
          }).interfaces.policy.factor_names;
      in
      {
        unstated_factors = factor_names { policy.adapter = "auditor"; };
        stated_factors = factor_names {
          policy.adapter = "auditor";
          factors.phrase = { };
        };
      };
    expectation = {
      unstated_factors = null;
      stated_factors = [ "phrase" ];
    };
  }
  {
    name = "the roles of a user assemble without errors";
    outcome = role_machine.errors;
    expectation = [ ];
  }
  {
    name = "a role depends on the role of the same flavor and the same user";
    outcome = map (user_name: (bound_terminal user_name).theme_name) [
      "alice"
      "bob"
    ];
    expectation = [
      "alice:latte"
      "bob:mocha"
    ];
  }
  {
    name = "a port of the machine receives the role of every user by its name";
    outcome = (desktop_interface "session.greeter").user_names;
    expectation = [
      "alice"
      "bob"
    ];
  }
  {
    name =
      "a port of the machine receives what the roles of every user "
      + "contribute to a port, by the name of the user";
    outcome = (desktop_interface "session.services").user_files;
    expectation = {
      alice = [ ".config/kitty/kitty.conf" ];
      bob = [ ".config/kitty/kitty.conf" ];
    };
  }
  {
    name =
      "a port of system receives what the roles of every user contribute "
      + "to a port, below the names of the flavor and the user";
    outcome = role_machine.interfaces."system.archive".user_files;
    expectation = {
      "desktop.alice" = [ ".config/kitty/kitty.conf" ];
      "desktop.bob" = [ ".config/kitty/kitty.conf" ];
    };
  }
  {
    name =
      "a role that depends on a port which receives the contributions "
      + "of that role is a cycle";
    outcome = map module_system.error.description reception_cycle.errors;
    expectation = [
      (
        "preferences.alice.flavors.desktop.terminal -> "
        + "flavors.desktop.services: cycle of dependencies"
      )
    ];
  }
  {
    name =
      "a contribution record names its contributor, the key of its port, "
      + "its entries, its receiver and its value";
    outcome = filter home_presence role_machine.contribution_records;
    expectation = [
      {
        path = [
          "preferences"
          "alice"
          "flavors"
          "desktop"
          "applications"
          "terminal"
        ];
        key = "flavors.(flavor).applications.terminal";
        entry_names = {
          flavor = "desktop";
          user = "alice";
        };
        receiver_path = [ "preferences" ];
        value.files = [ ".config/kitty/kitty.conf" ];
      }
      {
        path = [
          "preferences"
          "bob"
          "flavors"
          "desktop"
          "applications"
          "terminal"
        ];
        key = "flavors.(flavor).applications.terminal";
        entry_names = {
          flavor = "desktop";
          user = "bob";
        };
        receiver_path = [ "preferences" ];
        value.files = [ ".config/kitty/kitty.conf" ];
      }
    ];
  }
  {
    name = "the manifest records the entries of every node";
    outcome = map (entry: entry.entry_names) (
      filter bound_manifest_presence role_machine.manifest
    );
    expectation = [
      {
        flavor = "desktop";
        user = "alice";
      }
      {
        flavor = "desktop";
        user = "bob";
      }
    ];
  }
  {
    name =
      "a contribution reaches every node of its receiver whose entries "
      + "agree, and an addressed one the node of its address alone";
    outcome = {
      desktop = sink_lines "desktop";
      gaming = sink_lines "gaming";
    };
    expectation = {
      desktop = [
        "every flavor"
        "one flavor"
      ];
      gaming = [ "every flavor" ];
    };
  }
  {
    name =
      "a contribution that reaches no node of a port that loses none "
      + "is a delivery absence";
    outcome =
      let
        inherit (delivery_machine "gaming" bare_gaming) errors;
      in
      map module_system.error.description errors;
    expectation = [
      (
        "system.source.contributions[1]: contribution lost, no reachable "
        + "node of port flavors.(flavor).sink"
      )
    ];
  }
  {
    name =
      "a dependency on a collection receives the interface of every "
      + "entry, filled with the defaults of its structure";
    outcome = {
      inherit (interface_machine.interfaces."system.git") editor_command;
      zed = interface_machine.interfaces."system.editors.zed";
    };
    expectation = {
      editor_command = "zed";
      zed = {
        command = "zed";
        desktop_entry = null;
      };
    };
  }
  {
    name = "a setting of the port and one of the adapter of the same name keep both costs";
    outcome = map (entry: entry.setting_costs) shared_setting_machine.manifest;
    expectation = [
      {
        port.package = "reboot";
        adapter.package = "activation";
      }
    ];
  }
  {
    name = "a configuration that nests a recursive port three times assembles without errors";
    outcome = recursive_machine.errors;
    expectation = [ ];
  }
  {
    name =
      "a dependency below a recursion takes the node of the same entry at "
      + "every depth, and one above it the node of its own ancestor";
    outcome = {
      volumes = mapAttrs (_: volume: { inherit (volume) partition path; }) (
        depth_interfaces ""
      );
      labels = mapAttrs (_: file_system: file_system.label) (
        depth_interfaces ".filesystem"
      );
    };
    expectation = {
      volumes = mapAttrs (_: text: {
        partition = "disk";
        path = text;
      }) depth_paths;
      labels = depth_paths;
    };
  }
  {
    name = "the collection of a recursive port contains the entries of its own depth alone";
    outcome = {
      outer = recursive_machine.interfaces."${disk_text}.subpool".volumes;
      depths = mapAttrs (_: subpool: subpool.volumes) subpool_interfaces;
    };
    expectation = {
      outer = [
        "root"
        "vault"
      ];
      depths = {
        first = [ "root" ];
        second = [ "leaf" ];
        third = [ "tip" ];
      };
    };
  }
  {
    name = "a map outside a recursion names the node of every depth by its full path";
    outcome =
      attrNames
        recursive_machine.interfaces."system.storage.mounts".file_systems;
    expectation = [
      "system.disk.root"
      "system.disk.vault"
      "system.disk.vault.root"
      "system.disk.vault.root.leaf"
      "system.disk.vault.root.leaf.tip"
    ];
  }
  {
    name =
      "a reception below a recursion groups the contributions of its own "
      + "depth by the names of the entries the receiver lacks";
    outcome = {
      outer = recursive_machine.interfaces."${disk_text}.subpool".offers;
      depths = mapAttrs (_: subpool: subpool.offers) subpool_interfaces;
    };
    expectation = {
      outer = {
        root = [ "root" ];
        vault = [ "vault" ];
      };
      depths = {
        first.root = [ "root" ];
        second.leaf = [ "leaf" ];
        third.tip = [ "tip" ];
      };
    };
  }
  {
    name =
      "an address of one name reaches the innermost entry of that name at "
      + "every depth, and an address of a list of names the path it states";
    outcome = {
      outer = recursive_machine.interfaces."${outer_root_text}.filesystem".notes;
      second = (depth_interfaces ".filesystem").second.notes;
      third = (depth_interfaces ".filesystem").third.notes;
    };
    expectation = {
      outer = [ "innermost root" ];
      second = [
        "innermost root"
        "root below vault"
      ];
      third = [ ];
    };
  }
  {
    name = "an error of an implementation below a recursion names its full nested path";
    outcome = recursive_descriptions (leaf_machine {
      adapter = "linear";
      filesystem = {
        adapter = "ext4";
        label = "broken";
      };
    });
    expectation = [
      (
        "${depth_texts.third}.filesystem.label: "
        + "expected a label of a volume, found broken"
      )
    ];
  }
  {
    name = "a dependency absence below a recursion names its full nested path";
    outcome = recursive_descriptions (leaf_machine {
      filesystem.adapter = "ext4";
    });
    expectation = [
      (
        "${depth_texts.third}.filesystem: dependency volume needs a node of port "
        + "system.storage.pools.(pool).partitions.(partition).subpool.volumes.(volume) "
        + "with an adapter"
      )
    ];
  }
  {
    name = "the instances below a recursion record the innermost names of their entries";
    outcome = mapAttrs (
      _: text: recursive_machine.instances.${text}.entry_names
    ) depth_texts;
    expectation =
      let
        names = volume: {
          pool = "system";
          partition = "disk";
          inherit volume;
        };
      in
      {
        first = names "vault";
        second = names "root";
        third = names "leaf";
        fourth = names "tip";
      };
  }
  {
    name =
      "an enclosing place resolves to the nearest enclosing node at depth "
      + "1, 2 and 3, and to nothing outside a recursion";
    outcome = {
      outer = recursive_machine.interfaces."${disk_text}.subpool".enclosure;
      depths = mapAttrs enclosure_value subpool_interfaces;
    };
    expectation = {
      outer = null;
      depths = {
        first = "system.disk";
        second = "system.disk.vault";
        third = "system.disk.vault.root";
      };
    };
  }
  {
    name =
      "an enclosing place never resolves to the dependent itself, a sibling "
      + "or a deeper node";
    outcome = {
      sibling = recursive_machine.interfaces.${outer_root_text}.enclosure;
      depths = mapAttrs enclosure_value (depth_interfaces "");
    };
    expectation = {
      sibling = null;
      depths = {
        first = null;
        second = "system.disk.vault";
        third = "system.disk.vault.root";
        fourth = "system.disk.vault.root.leaf";
      };
    };
  }
  {
    name =
      "an enclosing node comes before the node it encloses, so an "
      + "enclosing node that depends on it is a cycle";
    outcome =
      map module_system.error.description
        (assembly {
          tree = enclosing_tree;
          configuration.outer = {
            adapter = "container";
            inner.adapter = "content";
          };
        }).errors;
    expectation = [ "outer.inner -> outer: cycle of dependencies" ];
  }
]
