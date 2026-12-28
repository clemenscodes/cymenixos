{
  module_system,
  recursion_fixture,
  tree_fixture,
}:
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
    cost
    port
    structure
    type
    ;
  assembly = import ../. { inherit module_system; };
  inherit (tree_fixture) directory scope;
  machine_assembly =
    configuration:
    assembly {
      inherit (tree_fixture) tree;
      inherit configuration;
      keys = [
        "system"
        "flavors"
      ];
    };
  machine = machine_assembly tree_fixture.machine;
  menu_entries = "desktop:vmlinuz-6.18 gaming:cachyos-6.19";
  init_interface = flavor: machine.interfaces."flavors.${flavor}.startup.init";
  kernel_image = flavor: (init_interface flavor).kernel_image;
  editor_machine = machine_assembly (
    tree_fixture.machine
    // {
      system = tree_fixture.machine.system // tree_fixture.editors.system;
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
  kernel_interface_tree =
    let
      inherit (system_interface) ports;
      kernel_port = port {
        adapters = cardinality.optional;
        adapter_cost = cost.activation;
        markers = [ (module_system.marker "startup.kernel") ];
        interface = structure "kernel interface" {
          interface = structure.field type.text { };
        };
      };
      tool_port = port {
        adapters = cardinality.optional;
        adapter_cost = cost.activation;
      };
      tool_adapter =
        name: kernel_interfaces:
        directory (adapter {
          port = ports.tool;
          inherit name kernel_interfaces;
          implementation = _: { };
        }) { };
      offering_adapter =
        name: kernel_interfaces:
        directory (adapter {
          port = ports.tool;
          inherit name kernel_interfaces;
          realizations = [ "notes" ];
          implementation = _: { };
        }) { };
      system_interface = module_system.tree (scope {
        kernel = directory kernel_port {
          first_kernel = directory (adapter {
            port = ports.kernel;
            name = "first_kernel";
            implementation = _: { interface.interface = "first_system"; };
          }) { };
        };
        tool = directory tool_port {
          bound = tool_adapter "bound" [ "second_system" ];
          fitting = tool_adapter "fitting" [ "first_system" ];
          free = tool_adapter "free" [ ];
          unstated = offering_adapter "unstated" [ ];
          stated = offering_adapter "stated" [ "first_system" ];
        };
      });
    in
    system_interface;
  realization_tree =
    let
      inherit (realization_scope) ports;
      plain_port = port {
        adapters = cardinality.optional;
        adapter_cost = cost.activation;
      };
      reader_port = port {
        adapters = cardinality.optional;
        adapter_cost = cost.activation;
        dependencies.offers = type.realizations "services" (
          structure "service offer" { name = structure.field type.text { }; }
        );
        interface = structure "reader interface" {
          names = structure.list_field type.text;
        };
      };
      realization_scope = module_system.tree (scope {
        provider = directory plain_port {
          demanding = directory (adapter {
            port = ports.provider;
            name = "demanding";
            kernel_interfaces = [ "fixture_system" ];
            realizations = [ "services" ];
            required_realizations = [ "services" ];
            implementation = _: {
              interface.realization.services = [ { name = "first_service"; } ];
            };
          }) { };
          misshapen = directory (adapter {
            port = ports.provider;
            name = "misshapen";
            kernel_interfaces = [ "fixture_system" ];
            realizations = [ "services" ];
            implementation = _: { interface.realization.services = [ { name = 1; } ]; };
          }) { };
          offering = directory (adapter {
            port = ports.provider;
            name = "offering";
            kernel_interfaces = [ "fixture_system" ];
            realizations = [ "services" ];
            implementation = _: {
              interface.realization.services = [ { name = "first_service"; } ];
            };
          }) { };
        };
        bystander = directory plain_port {
          silent = directory (adapter {
            port = ports.bystander;
            name = "silent";
            implementation = _: { interface.realization.services.name = "hidden_service"; };
          }) { };
        };
        reader = directory reader_port {
          collecting = directory (adapter {
            port = ports.reader;
            name = "collecting";
            kernel_interfaces = [ "fixture_system" ];
            implementation =
              { dependencies, ... }:
              {
                interface.names = map (offer: offer.value.name) dependencies.offers;
              };
          }) { };
        };
      });
    in
    realization_scope;
  realization_machine = assembly {
    tree = realization_tree;
    configuration = {
      provider.adapter = "offering";
      bystander.adapter = "silent";
      reader.adapter = "collecting";
    };
  };
  kernel_interface_errors =
    tool:
    let
      outcome = assembly {
        tree = kernel_interface_tree;
        configuration = {
          kernel.adapter = "first_kernel";
          tool.adapter = tool;
        };
      };
    in
    map (stated_error: stated_error.path) outcome.errors;
  filling_tree =
    let
      inherit (filling) ports;
      sink_line = structure "sink line" {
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
                kernel_interfaces = [ "fixture_system" ];
                realizations = [ "sink" ];
                implementation = _: {
                  interface.realization.sink = [ { line = "x"; } ];
                };
              }) { };
            };
        sink =
          directory
            (port {
              adapters = cardinality.optional;
              adapter_cost = cost.activation;
              interface = structure "sink interface" {
                lines = structure.field (type.list sink_line) { };
              };
            })
            {
              file = directory (adapter {
                port = ports.sink;
                name = "file";
                kernel_interfaces = [ "fixture_system" ];
                dependencies.lines = type.realizations "sink" sink_line;
                implementation =
                  { dependencies, ... }:
                  {
                    interface.lines = map (offer: offer.value) dependencies.lines;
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
        };
      }).errors;
  specification_tree =
    let
      inherit (specification) ports;
      sink_line =
        structure.specification
          (structure "sink line" {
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
                kernel_interfaces = [ "fixture_system" ];
                realizations = [ "sink" ];
                implementation = _: {
                  interface.realization.sink = [ { line = ""; } ];
                };
              }) { };
            };
        sink =
          directory
            (port {
              adapters = cardinality.optional;
              adapter_cost = cost.activation;
            })
            {
              file = directory (adapter {
                port = ports.sink;
                name = "file";
                kernel_interfaces = [ "fixture_system" ];
                dependencies.lines = type.realizations "sink" sink_line;
                implementation = _: { };
              }) { };
            };
      });
    in
    specification;
  record_tree =
    let
      inherit (records) ports;
      provider_path = offer: offer.path;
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
                kernel_interfaces = [ "fixture_system" ];
                realizations = [ "sink" ];
                implementation = _: {
                  interface.realization.sink = [ { line = "x"; } ];
                };
              }) { };
            };
        sink =
          directory
            (port {
              adapters = cardinality.optional;
              adapter_cost = cost.activation;
              interface = structure "sink interface" {
                providers = structure.field (type.list (type.list type.text)) { };
              };
            })
            {
              file = directory (adapter {
                port = ports.sink;
                name = "file";
                kernel_interfaces = [ "fixture_system" ];
                dependencies.lines = type.realizations "sink" (
                  structure "sink line" {
                    line = structure.field type.text { };
                  }
                );
                implementation =
                  { dependencies, ... }:
                  {
                    interface.providers = map provider_path dependencies.lines;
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
      line = structure "line" {
        line = structure.field type.text { };
      };
      delivery = module_system.tree (scope {
        system = scope {
          address = directory source_port {
            hint = directory (adapter {
              port = ports.system.address;
              name = "hint";
              kernel_interfaces = [ "fixture_system" ];
              realizations = [ "sink" ];
              required_realizations = [ "sink" ];
              implementation =
                { node, ... }:
                {
                  interface.realization.sink.entries.${node.flavor_name} = {
                    line = "one flavor";
                  };
                };
            }) { };
          };
          source = directory source_port {
            writer = directory (adapter {
              port = ports.system.source;
              name = "writer";
              kernel_interfaces = [ "fixture_system" ];
              realizations = [ "sink" ];
              implementation = _: {
                interface.realization.sink = [ { line = "every flavor"; } ];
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
                    interface = structure "sink interface" {
                      lines = structure.list_field type.text;
                    };
                  })
                  {
                    file = directory (adapter {
                      port = ports.flavors.sink;
                      name = "file";
                      kernel_interfaces = [ "fixture_system" ];
                      dependencies.lines = type.realizations "sink" line;
                      implementation =
                        { dependencies, ... }:
                        {
                          interface.lines = map (offer: offer.value.line) dependencies.lines;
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
        system = {
          address = {
            adapter = "hint";
            inherit flavor_name;
          };
          source = {
            adapter = "writer";
            inherit flavor_name;
          };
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
  realization_cycle_tree =
    let
      inherit (realization_loop) ports;
      role_marker = module_system.marker "role";
      realization_loop = module_system.tree (scope {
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
                      kernel_interfaces = [ "fixture_system" ];
                      realizations = [ "home" ];
                      implementation = _: {
                        interface.realization.home = [ { files = [ "kitty" ]; } ];
                      };
                    }) { };
                  };
              services =
                directory
                  (port {
                    adapters = cardinality.optional;
                    adapter_cost = cost.activation;
                  })
                  {
                    runner = directory (adapter {
                      port = ports.flavors.services;
                      name = "runner";
                      kernel_interfaces = [ "fixture_system" ];
                      dependencies.homes = type.realizations "home" (
                        structure "home" {
                          files = structure.list_field type.text;
                        }
                      );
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
        }) { };
      });
    in
    realization_loop;
  realization_cycle = assembly {
    tree = realization_cycle_tree;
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
          default_selection = structure.field type.boolean { };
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
        interface = structure "history interface" {
          pages = structure.field (type.list page) { };
        };
      };
      browser =
        name:
        adapter {
          port = ports.browsers;
          inherit name;
          kernel_interfaces = [ "fixture_system" ];
          realizations = [ "history" ];
          implementation =
            { node, ... }:
            {
              interface = {
                command = name;
                default_selection = node.default_browser == name;
                realization.history = [ { address = name; } ];
              };
            };
        };
      command = browser_interface: browser_interface.command;
      default_presence = browser_interface: browser_interface.default_selection;
      browser_scope = module_system.tree (scope {
        browsers = directory browsers_port {
          brave = directory (browser "brave") { };
          firefox = directory (browser "firefox") { };
        };
        history = directory history_port {
          journal = directory (adapter {
            port = ports.history;
            name = "journal";
            kernel_interfaces = [ "fixture_system" ];
            dependencies.pages = type.realizations "history" page;
            implementation =
              { dependencies, ... }:
              {
                interface.pages = map (offer: offer.value) dependencies.pages;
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
  recursive_assembly =
    configuration:
    assembly {
      inherit (recursion_fixture) tree;
      inherit configuration;
      keys = [ "system" ];
    };
  recursive_machine = recursive_assembly recursion_fixture.machine;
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
      "the realizations of the adapters of a port of a list reach a reader as one list of"
      + " values";
    outcome = browser_assembly.interfaces.history.pages;
    expectation = [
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
    name = "a realization of system reaches its reader in every flavor";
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
            editor_configuration = tree_fixture.machine // {
              system = tree_fixture.machine.system // {
                text.editors = tree_fixture.editors.system.text.editors // {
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
    name = "a port without a collection retains the digest of its settings alone";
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
        inherit (tree_fixture) tree;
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
    name = "a reader pulls the realization of every adapter that offers its channel and no other";
    outcome = {
      inherit (realization_machine) errors;
      names = realization_machine.interfaces.reader.names;
    };
    expectation = {
      errors = [ ];
      names = [ "first_service" ];
    };
  }
  {
    name = "a realization that misses the structure of its reader is an error at its provider";
    outcome =
      let
        misshapen_outcome = assembly {
          tree = realization_tree;
          configuration = {
            provider.adapter = "misshapen";
            reader.adapter = "collecting";
          };
        };
      in
      map (stated_error: stated_error.path) misshapen_outcome.errors;
    expectation = [
      [
        "provider"
        "realization"
        "services"
        0
        "name"
      ]
    ];
  }
  {
    name = "the assembly yields the realizations of every instance by its path";
    outcome = {
      inherit (realization_machine.realizations) provider reader;
    };
    expectation = {
      provider.services = [ { name = "first_service"; } ];
      reader = null;
    };
  }
  {
    name = "a required realization that no selected adapter reads is an error at its provider";
    outcome =
      let
        unread_outcome = assembly {
          tree = realization_tree;
          configuration.provider.adapter = "demanding";
        };
        read_outcome = assembly {
          tree = realization_tree;
          configuration = {
            provider.adapter = "demanding";
            reader.adapter = "collecting";
          };
        };
      in
      {
        unread_paths = map (stated_error: stated_error.path) unread_outcome.errors;
        read_errors = read_outcome.errors;
      };
    expectation = {
      unread_paths = [
        [
          "provider"
          "realization"
          "services"
        ]
      ];
      read_errors = [ ];
    };
  }
  {
    name = "the realization of an adapter is no field of the interface its readers receive";
    outcome = realization_machine.interfaces.provider ? realization;
    expectation = false;
  }
  {
    name = "an adapter that lacks the interface of the kernel is an error at its interfaces";
    outcome = kernel_interface_errors "bound";
    expectation = [
      [
        "tool"
        "kernel_interfaces"
      ]
    ];
  }
  {
    name = "an adapter that supports the interface of the kernel, or states none, conforms";
    outcome = {
      fitting = kernel_interface_errors "fitting";
      free = kernel_interface_errors "free";
    };
    expectation = {
      fitting = [ ];
      free = [ ];
    };
  }
  {
    name = "an adapter that offers a channel but states no interface of the kernel is an error";
    outcome = {
      unstated = kernel_interface_errors "unstated";
      stated = kernel_interface_errors "stated";
    };
    expectation = {
      unstated = [
        [
          "tool"
          "kernel_interfaces"
        ]
      ];
      stated = [ ];
    };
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
    name = "a realization reaches its reader filled with its defaults";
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
    name = "a realization that breaks a specification of its channel is an error at it";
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
          "realization"
          "sink"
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
    name = "a reader receives every offer of its channel with the path of its provider";
    outcome =
      (assembly {
        tree = record_tree;
        configuration = {
          log.adapter = "svlogd";
          sink.adapter = "file";
        };
      }).interfaces.sink.providers;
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
    name = "a required port of the fixture takes exactly one adapter";
    outcome = tree_fixture.kernel_port.adapters == cardinality.required;
    expectation = true;
  }
  {
    name = "an optional collection that the configuration lacks is nothing";
    outcome =
      let
        inherit (optional_tree) ports;
        factor_location = type.option (type.collection ports.factors);
        optional_texts = type.option (type.list type.text);
        optional_tree = module_system.tree (scope {
          policy =
            directory
              (port {
                adapters = cardinality.optional;
                adapter_cost = cost.activation;
                dependencies.factors = factor_location;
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
      "a port of the machine reads what the roles of every user "
      + "offer in a channel, by the name of the user";
    outcome = (desktop_interface "session.services").user_files;
    expectation = {
      alice = [ ".config/kitty/kitty.conf" ];
      bob = [ ".config/kitty/kitty.conf" ];
    };
  }
  {
    name =
      "a port of system reads what the roles of every user offer in a "
      + "channel, by the names of the flavor and the user";
    outcome = role_machine.interfaces."system.archive".user_files;
    expectation = {
      "desktop.alice" = [ ".config/kitty/kitty.conf" ];
      "desktop.bob" = [ ".config/kitty/kitty.conf" ];
    };
  }
  {
    name =
      "a role that depends on a port which reads the realization "
      + "of that role is no cycle, since a realization orders nothing";
    outcome = map module_system.error.description realization_cycle.errors;
    expectation = [ ];
  }
  {
    name = "the assembly yields the realization of every role of every user by its path";
    outcome = {
      inherit (role_machine.realizations)
        "preferences.alice.flavors.desktop.applications.terminal"
        "preferences.bob.flavors.desktop.applications.terminal"
        ;
    };
    expectation = {
      "preferences.alice.flavors.desktop.applications.terminal".home = [
        { files = [ ".config/kitty/kitty.conf" ]; }
      ];
      "preferences.bob.flavors.desktop.applications.terminal".home = [
        { files = [ ".config/kitty/kitty.conf" ]; }
      ];
    };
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
      "a realization reaches every reader whose entries agree, and one "
      + "offered to an entry the readers of that entry alone";
    outcome = {
      desktop = sink_lines "desktop";
      gaming = sink_lines "gaming";
    };
    expectation = {
      desktop = [
        "one flavor"
        "every flavor"
      ];
      gaming = [ "every flavor" ];
    };
  }
  {
    name =
      "a required realization offered to an entry that no reader of that entry reads is an"
      + " error at its provider";
    outcome =
      map (stated_error: stated_error.path)
        (delivery_machine "gaming" (sink_flavors // { gaming = { }; })).errors;
    expectation = [
      [
        "system"
        "address"
        "realization"
        "sink"
      ]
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
    name = "a setting of the port and one of the adapter of the same name retain both costs";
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
      "a reader below a recursion receives the realizations of its own depth, which it "
      + "groups by the names of their entries";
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
      "a realization offered to an entry reaches every reader whose innermost entry "
      + "has that name, at every depth";
    outcome = {
      outer = recursive_machine.interfaces."${outer_root_text}.filesystem".notes;
      second = (depth_interfaces ".filesystem").second.notes;
      third = (depth_interfaces ".filesystem").third.notes;
    };
    expectation = {
      outer = [ "innermost root" ];
      second = [ "innermost root" ];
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
      "an enclosing location resolves to the nearest enclosing node at depth "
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
      "an enclosing location never resolves to the dependent itself, a sibling "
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
