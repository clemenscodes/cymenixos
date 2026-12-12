{ module_system }:
let
  inherit (builtins) filter match;
  fixture = import ../../tree/tests/fixture { inherit module_system; };
  machine_check =
    value:
    module_system.configuration {
      inherit (fixture) tree;
      inherit value;
      keys = [
        "system"
        "flavors"
      ];
    };
  editor_check =
    editors:
    machine_check (
      fixture.machine
      // {
        system = fixture.machine.system // editors;
      }
    );
  machine_errors = value: (machine_check value).errors;
  editor_pattern = "system[.]text[.]editors[.].*";
  editor_instance = instance: match editor_pattern instance.text != null;
  editor_instances = filter editor_instance;
  desktop = {
    startup = {
      kernel.adapter = "linux";
      init.adapter = "runit";
    };
  };
  flavors = {
    default_flavor = "desktop";
    inherit desktop;
  };
  inherit (module_system)
    adapter
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (fixture) directory scope;
  refusal_error =
    { path, ... }:
    [
      {
        variant = "refusal";
        inherit path;
      }
    ];
  refusing_settings =
    name:
    structure.specification (structure name {
      level = structure.field type.text { default = "info"; };
    }) { errors = refusal_error; };
  log_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.activation;
    settings = refusing_settings "log";
  };
  log_adapter =
    name: settings:
    adapter {
      port = log_tree.ports.log;
      inherit name settings;
      implementation = _: { };
    };
  journal_settings = structure "journal" {
    size = structure.field type.integer { };
  };
  log_tree = module_system.tree (scope {
    log = directory log_port {
      file = directory (log_adapter "file" (refusing_settings "file")) { };
      journal = directory (log_adapter "journal" journal_settings) { };
    };
  });
  log_errors =
    value:
    (module_system.configuration {
      tree = log_tree;
      inherit value;
    }).errors;
  browser_port = port {
    adapters = cardinality.list;
    adapter_cost = cost.activation;
    settings = structure "browsers" {
      default_browser = structure.field (type.option type.selection) {
        default = null;
      };
    };
  };
  browser_adapter =
    name:
    adapter {
      port = browser_tree.ports.browsers;
      inherit name;
      settings = structure name {
        profile = structure.field type.text { default = "default"; };
      };
      implementation = _: { };
    };
  browser_tree = module_system.tree (scope {
    browsers = directory browser_port {
      brave = directory (browser_adapter "brave") { };
      firefox = directory (browser_adapter "firefox") { };
    };
  });
  browser_check =
    browsers:
    module_system.configuration {
      tree = browser_tree;
      value = { inherit browsers; };
    };
  browser_view = instance: {
    inherit (instance)
      text
      path
      entry_names
      settings
      ;
    adapter = instance.adapter.name;
  };
  browser_views = browsers: map browser_view (browser_check browsers).instances;
  player_port = port {
    adapters = cardinality.list;
    adapter_cost = cost.activation;
    settings = structure "players" {
      default_player = structure.field type.selection { default = "mpv"; };
      association = structure.field (structure "association" {
        video = structure.field (type.option type.selection) { default = null; };
      }) { default = { }; };
    };
  };
  profile_port = port {
    adapters = cardinality.multiple "profile";
    adapter_cost = cost.activation;
    collection = structure "profiles" {
      default_profile = structure.field type.entry { default = "main"; };
      fallback = structure.field (structure "fallback" {
        profile = structure.field (type.option type.entry) { default = null; };
      }) { default = { }; };
    };
  };
  plain_adapter =
    port_view: name:
    adapter {
      port = port_view;
      inherit name;
      implementation = _: { };
    };
  name_tree = module_system.tree (scope {
    players = directory player_port {
      mpv = directory (plain_adapter name_tree.ports.players "mpv") { };
      vlc = directory (plain_adapter name_tree.ports.players "vlc") { };
    };
    profiles = directory profile_port {
      plain = directory (plain_adapter name_tree.ports.profiles "plain") { };
    };
  });
  name_errors =
    value:
    (module_system.configuration {
      tree = name_tree;
      inherit value;
    }).errors;
  browser_errors = browsers: (browser_check browsers).errors;
  binding_fixture = import ./fixture { inherit module_system; };
  binding_machine = binding_fixture.machine;
  binding_check =
    value:
    module_system.configuration {
      inherit (binding_fixture) tree;
      inherit value;
      keys = [
        "system"
        "flavors"
        "preferences"
      ];
    };
  binding_errors = value: (binding_check value).errors;
  terminal_instance =
    instance: instance.directory == "flavors/applications/terminal";
  terminal_view = instance: {
    inherit (instance) text entry_names settings;
    adapter = instance.adapter.name;
  };
  terminal_views =
    value:
    let
      inherit (binding_check value) instances;
    in
    map terminal_view (filter terminal_instance instances);
  instance_text = instance: instance.text;
  instance_texts = value: map instance_text (binding_check value).instances;
  preferred_machine = preferences: binding_machine // { inherit preferences; };
  accounts_machine =
    accounts:
    binding_machine
    // {
      system.users = { inherit accounts; };
    };
  socket_preference.alice.applications.terminal.adapters.kitty.socket =
    "unix:/tmp/alice";
  desktop_terminal = binding_machine.flavors.desktop.applications.terminal;
  two_flavors = binding_machine // {
    flavors = binding_machine.flavors // {
      gaming = binding_machine.flavors.desktop;
    };
  };
  bound_path = [
    "preferences"
    "alice"
    "flavors"
    "desktop"
    "applications"
    "terminal"
  ];
in
[
  {
    name = "the configuration of the fixture has no errors";
    outcome =
      (machine_check fixture.machine).errors
      ++ (editor_check fixture.editors.system).errors;
    expectation = [ ];
  }
  {
    name =
      "every node is an instance with its path, its entries and "
      + "its settings filled with their defaults";
    outcome = map (instance: {
      inherit (instance)
        text
        directory
        entry_names
        node
        settings
        collection
        ;
      adapter = instance.adapter.name or null;
    }) (machine_check fixture.machine).instances;
    expectation = [
      {
        text = "flavors.desktop";
        directory = "flavors";
        entry_names = {
          flavor = "desktop";
        };
        node = { };
        settings = { };
        collection = {
          default_flavor = "desktop";
        };
        adapter = null;
      }
      {
        text = "flavors.gaming";
        directory = "flavors";
        entry_names = {
          flavor = "gaming";
        };
        node = { };
        settings = { };
        collection = {
          default_flavor = "desktop";
        };
        adapter = null;
      }
      {
        text = "system.startup.bootloader";
        directory = "system/startup/bootloader";
        entry_names = { };
        node = {
          menu_timeout = 3;
        };
        settings = { };
        collection = { };
        adapter = "grub";
      }
      {
        text = "flavors.desktop.startup.init";
        directory = "flavors/startup/init";
        entry_names = {
          flavor = "desktop";
        };
        node = { };
        settings = { };
        collection = { };
        adapter = "runit";
      }
      {
        text = "flavors.desktop.startup.kernel";
        directory = "flavors/startup/kernel";
        entry_names = {
          flavor = "desktop";
        };
        node = {
          version = "6.18";
        };
        settings = { };
        collection = { };
        adapter = "linux";
      }
      {
        text = "flavors.gaming.startup.init";
        directory = "flavors/startup/init";
        entry_names = {
          flavor = "gaming";
        };
        node = { };
        settings = { };
        collection = { };
        adapter = "runit";
      }
      {
        text = "flavors.gaming.startup.kernel";
        directory = "flavors/startup/kernel";
        entry_names = {
          flavor = "gaming";
        };
        node = {
          version = "6.19";
        };
        settings = { };
        collection = { };
        adapter = "cachyos";
      }
    ];
  }
  {
    name = "an entry receives its collection and an adapter its own settings";
    outcome = map (instance: {
      inherit (instance) text settings collection;
    }) (editor_instances (editor_check fixture.editors.system).instances);
    expectation = [
      {
        text = "system.text.editors.neovim";
        settings = {
          arguments = [ ];
        };
        collection = {
          default_editor = "neovim";
        };
      }
      {
        text = "system.text.editors.zed";
        settings = {
          arguments = [ "--wait" ];
        };
        collection = {
          default_editor = "neovim";
        };
      }
    ];
  }
  {
    name = "a collection states its settings and the names of its entries";
    outcome = map (collection: {
      inherit (collection) path settings names;
    }) (machine_check fixture.machine).collections;
    expectation = [
      {
        path = [ "flavors" ];
        settings = {
          default_flavor = "desktop";
        };
        names = [
          "desktop"
          "gaming"
        ];
      }
    ];
  }
  {
    name = "a key that the tree does not declare is a key absence";
    outcome = machine_errors {
      inherit flavors;
      system.startup.loader = { };
    };
    expectation = [
      {
        variant = "key_absence";
        path = [
          "system"
          "startup"
          "loader"
        ];
        key = "system.startup";
      }
    ];
  }
  {
    name = "a root outside the keys of the start is a key exclusion";
    outcome =
      (module_system.configuration {
        inherit (fixture) tree;
        value = { inherit flavors; };
        keys = [ "system" ];
      }).errors;
    expectation = [
      {
        variant = "key_exclusion";
        path = [ "flavors" ];
        keys = [ "system" ];
      }
    ];
  }
  {
    name = "a key the root of the tree lacks is a key absence at the root";
    outcome = map module_system.error.description (machine_errors {
      inherit flavors;
      firmware = { };
    });
    expectation = [
      "firmware: no such key at the root"
    ];
  }
  {
    name = "a required port that a stated scope leaves out is a node absence";
    outcome = machine_errors {
      flavors = {
        default_flavor = "desktop";
        desktop.startup.init.adapter = "runit";
      };
    };
    expectation = [
      {
        variant = "node_absence";
        path = [
          "flavors"
          "desktop"
          "startup"
          "kernel"
        ];
        key = "flavors.(flavor).startup.kernel";
      }
    ];
  }
  {
    name = "a port of multiple adapters without an entry lacks only the settings it requires";
    outcome = machine_errors { flavors = { }; };
    expectation = [
      {
        variant = "field_absence";
        path = [
          "flavors"
          "default_flavor"
        ];
        structure_name = "flavors";
      }
    ];
  }
  {
    name =
      "a port of a list of adapters makes an instance of every adapter it selects,"
      + " at the settings of that adapter";
    outcome = browser_views {
      adapter = [
        "brave"
        "firefox"
      ];
      adapters.firefox.profile = "work";
    };
    expectation = [
      {
        text = "browsers.adapters.brave";
        path = [
          "browsers"
          "adapters"
          "brave"
        ];
        entry_names.adapter = "brave";
        settings.profile = "default";
        adapter = "brave";
      }
      {
        text = "browsers.adapters.firefox";
        path = [
          "browsers"
          "adapters"
          "firefox"
        ];
        entry_names.adapter = "firefox";
        settings.profile = "work";
        adapter = "firefox";
      }
    ];
  }
  {
    name = "a port of a list of adapters that selects none makes no instance";
    outcome = browser_views { };
    expectation = [ ];
  }
  {
    name = "a port of a list of adapters takes a list of names, never one name alone";
    outcome = map (found_error: found_error.variant) (browser_errors {
      adapter = "brave";
    });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a port of a list of adapters refuses a name it has no adapter of, at its index";
    outcome = browser_errors {
      adapter = [
        "brave"
        "chromium"
      ];
    };
    expectation = [
      {
        variant = "adapter_absence";
        path = [
          "browsers"
          "adapter"
          1
        ];
        key = "browsers";
        adapter_name = "chromium";
      }
    ];
  }
  {
    name = "a selection names one of the adapters its port selects";
    outcome = browser_errors {
      adapter = [ "brave" ];
      default_browser = "brave";
    };
    expectation = [ ];
  }
  {
    name = "a selection of an adapter its port does not select is refused";
    outcome = browser_errors {
      adapter = [ "brave" ];
      default_browser = "firefox";
    };
    expectation = [
      {
        variant = "selection_absence";
        path = [
          "browsers"
          "default_browser"
        ];
        key = "browsers";
        adapter_name = "firefox";
      }
    ];
  }
  {
    name = "a port of a list of adapters refuses a name it selects twice, at its index";
    outcome = browser_errors {
      adapter = [
        "brave"
        "brave"
      ];
    };
    expectation = [
      {
        variant = "selection_collision";
        path = [
          "browsers"
          "adapter"
          1
        ];
        key = "browsers";
        adapter_name = "brave";
      }
    ];
  }
  {
    name = "the default of a selection names one of the adapters its port selects";
    outcome = name_errors { players.adapter = [ "vlc" ]; };
    expectation = [
      {
        variant = "selection_absence";
        path = [
          "players"
          "default_player"
        ];
        key = "players";
        adapter_name = "mpv";
      }
    ];
  }
  {
    name = "a selection inside a structure of the settings is checked at its path";
    outcome = name_errors {
      players = {
        adapter = [ "mpv" ];
        association.video = "vlc";
      };
    };
    expectation = [
      {
        variant = "selection_absence";
        path = [
          "players"
          "association"
          "video"
        ];
        key = "players";
        adapter_name = "vlc";
      }
    ];
  }
  {
    name = "the default of an entry setting names an entry of its collection";
    outcome = name_errors { profiles.work.adapter = "plain"; };
    expectation = [
      {
        variant = "entry_absence";
        path = [
          "profiles"
          "default_profile"
        ];
        key = "profiles.(profile)";
        entry_name = "main";
      }
    ];
  }
  {
    name = "an entry setting inside a structure of the collection is checked at its path";
    outcome = name_errors {
      profiles = {
        main.adapter = "plain";
        fallback.profile = "spare";
      };
    };
    expectation = [
      {
        variant = "entry_absence";
        path = [
          "profiles"
          "fallback"
          "profile"
        ];
        key = "profiles.(profile)";
        entry_name = "spare";
      }
    ];
  }
  {
    name = "an entry whose name contains a dot is an entry name mismatch";
    outcome = name_errors {
      profiles = {
        main.adapter = "plain";
        "main.spare".adapter = "plain";
      };
    };
    expectation = [
      {
        variant = "entry_name_mismatch";
        path = [
          "profiles"
          "main.spare"
        ];
        key = "profiles.(profile)";
        entry_name = "main.spare";
      }
    ];
  }
  {
    name = "a required port stated without an adapter is an adapter selection absence";
    outcome = machine_errors {
      flavors = flavors // {
        desktop = desktop // {
          startup = desktop.startup // {
            kernel = { };
          };
        };
      };
    };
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
    name = "a port of multiple adapters left out entirely takes none and evaluates";
    outcome = machine_errors { };
    expectation = [ ];
  }
  {
    name =
      "an adapter that the port does not have is an adapter "
      + "absence, at the selection and at its settings";
    outcome = machine_errors {
      flavors = {
        default_flavor = "desktop";
        desktop.startup = {
          kernel = {
            adapter = "hurd";
            adapters.mach = { };
          };
          init.adapter = "runit";
        };
      };
    };
    expectation = [
      {
        variant = "adapter_absence";
        path = [
          "flavors"
          "desktop"
          "startup"
          "kernel"
          "adapter"
        ];
        key = "flavors.(flavor).startup.kernel";
        adapter_name = "hurd";
      }
      {
        variant = "adapter_absence";
        path = [
          "flavors"
          "desktop"
          "startup"
          "kernel"
          "adapters"
          "mach"
        ];
        key = "flavors.(flavor).startup.kernel";
        adapter_name = "mach";
      }
    ];
  }
  {
    name = "the settings of an adapter are checked against its structure";
    outcome =
      (editor_check {
        text.editors.zed = {
          adapter = "zed";
          adapters.zed.arguments = "--wait";
        };
      }).errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "system"
          "text"
          "editors"
          "zed"
          "adapters"
          "zed"
          "arguments"
        ];
        expectation = "a list";
        finding = "a text";
      }
    ];
  }
  {
    name = "a setting of a port is checked against its structure at its path";
    outcome = machine_errors {
      inherit flavors;
      system.startup.bootloader = {
        adapter = "grub";
        menu_timeout = "3";
      };
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "system"
          "startup"
          "bootloader"
          "menu_timeout"
        ];
        expectation = "an integer";
        finding = "a text";
      }
    ];
  }
  {
    name = "an entry named like a key of a node is an entry collision";
    outcome = machine_errors {
      flavors = flavors // {
        adapter = desktop;
      };
    };
    expectation = [
      {
        variant = "entry_collision";
        path = [
          "flavors"
          "adapter"
        ];
        key = "flavors.(flavor)";
        entry_name = "adapter";
      }
    ];
  }
  {
    name = "a setting naming no entry of its collection is an entry absence";
    outcome = machine_errors {
      flavors = flavors // {
        default_flavor = "gaming";
      };
    };
    expectation = [
      {
        variant = "entry_absence";
        path = [
          "flavors"
          "default_flavor"
        ];
        key = "flavors.(flavor)";
        entry_name = "gaming";
      }
    ];
  }
  {
    name = "a node that is no set of keys is a type mismatch";
    outcome = machine_errors {
      inherit flavors;
      system.startup = "grub";
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "system"
          "startup"
        ];
        expectation = "a set of keys";
        finding = "a text";
      }
    ];
  }
  {
    name = "the settings of an adapter meet the specifications of their type";
    outcome = log_errors {
      log = {
        adapter = "file";
        adapters.file = { };
      };
    };
    expectation = [
      {
        variant = "refusal";
        path = [ "log" ];
      }
      {
        variant = "refusal";
        path = [
          "log"
          "adapters"
          "file"
        ];
      }
    ];
  }
  {
    name = "the selected adapter is checked where its node states no settings";
    outcome = log_errors {
      log = {
        adapter = "journal";
        adapters.file = { };
      };
    };
    expectation = [
      {
        variant = "refusal";
        path = [ "log" ];
      }
      {
        variant = "refusal";
        path = [
          "log"
          "adapters"
          "file"
        ];
      }
      {
        variant = "field_absence";
        path = [
          "log"
          "adapters"
          "journal"
          "size"
        ];
        structure_name = "journal";
      }
    ];
  }
  {
    name = "an adapter settings field the structure lacks is an unknown field";
    outcome = log_errors {
      log = {
        adapter = "journal";
        adapters.journal = {
          size = 1;
          colour = 2;
        };
      };
    };
    expectation = [
      {
        variant = "refusal";
        path = [ "log" ];
      }
      {
        variant = "field_excess";
        path = [
          "log"
          "adapters"
          "journal"
          "colour"
        ];
        structure_name = "journal";
      }
    ];
  }
  {
    name =
      "the entry of a user binds the node of the flavor, "
      + "and every field the entry states wins";
    outcome = terminal_views (preferred_machine socket_preference);
    expectation = [
      {
        text = "preferences.alice.flavors.desktop.applications.terminal";
        entry_names = {
          flavor = "desktop";
          user = "alice";
        };
        settings = {
          socket = "unix:/tmp/alice";
          shell = "zsh";
        };
        adapter = "kitty";
      }
    ];
  }
  {
    name = "every user the admission names receives the value of the flavor";
    outcome = map instance_text (
      filter terminal_instance
        (binding_check (accounts_machine {
          alice = { };
          bob = { };
        })).instances
    );
    expectation = [
      "preferences.alice.flavors.desktop.applications.terminal"
      "preferences.bob.flavors.desktop.applications.terminal"
    ];
  }
  {
    name = "the node of a role in a flavor is no instance by itself";
    outcome = instance_texts binding_machine;
    expectation = [
      "flavors.desktop"
      "system.users"
      "flavors.desktop.startup.kernel"
      "preferences.alice.flavors.desktop.applications.terminal"
    ];
  }
  {
    name = "the entry of a user binds the role of every flavor";
    outcome = map instance_text (
      filter terminal_instance (binding_check two_flavors).instances
    );
    expectation = [
      "preferences.alice.flavors.desktop.applications.terminal"
      "preferences.alice.flavors.gaming.applications.terminal"
    ];
  }
  {
    name = "the bindings name the flavor and the user of every binding";
    outcome =
      map (binding: binding.entry_names)
        (binding_check two_flavors).bindings;
    expectation = [
      {
        flavor = "desktop";
        user = "alice";
      }
      {
        flavor = "gaming";
        user = "alice";
      }
    ];
  }
  {
    name = "an entry of a user the accounts lack is an admission absence";
    outcome = map module_system.error.description (
      binding_errors (preferred_machine {
        bob = { };
      })
    );
    expectation = [
      (
        "preferences.bob: port preferences.(user) admits only entries of "
        + "system.users.accounts, not bob"
      )
    ];
  }
  {
    name = "an account the admission names with a dot is an entry name mismatch";
    outcome = map (found_error: found_error.variant) (
      binding_errors (accounts_machine {
        alice = { };
        "first.last" = { };
      })
    );
    expectation = [ "entry_name_mismatch" ];
  }
  {
    name = "a port of the machine in the entry of a user is a marker absence";
    outcome = binding_errors (preferred_machine {
      alice.startup.kernel.adapter = "linux";
    });
    expectation = [
      {
        variant = "marker_absence";
        path = [
          "preferences"
          "alice"
          "startup"
        ];
        key = "flavors.(flavor).startup";
        entry_key = "preferences.(user)";
        marker_name = "role";
      }
    ];
  }
  {
    name = "a field the entry of a user states is checked at its place";
    outcome = binding_errors (preferred_machine {
      alice.applications.terminal.adapters.kitty.socket = 3;
    });
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "preferences"
          "alice"
          "applications"
          "terminal"
          "adapters"
          "kitty"
          "socket"
        ];
        expectation = "a text";
        finding = "an integer";
      }
    ];
  }
  {
    name = "an entry that selects another adapter with its settings binds it";
    outcome = terminal_views (preferred_machine {
      alice.applications.terminal = {
        adapter = "alacritty";
        adapters.alacritty.font = "Iosevka";
      };
    });
    expectation = [
      {
        text = "preferences.alice.flavors.desktop.applications.terminal";
        entry_names = {
          flavor = "desktop";
          user = "alice";
        };
        settings.font = "Iosevka";
        adapter = "alacritty";
      }
    ];
  }
  {
    name = "a bound node is checked in full at the path of its binding";
    outcome = binding_errors (preferred_machine {
      alice.applications.terminal.adapter = "alacritty";
    });
    expectation = [
      {
        variant = "field_absence";
        path = bound_path ++ [
          "adapters"
          "alacritty"
          "font"
        ];
        structure_name = "alacritty";
      }
    ];
  }
  {
    name = "the node of a role in a flavor is the default of every user";
    outcome = map (view: view.settings) (terminal_views binding_machine);
    expectation = [
      {
        socket = "unix:/tmp/kitty";
        shell = "zsh";
      }
    ];
  }
  {
    name = "an entry states a role the flavor leaves out";
    outcome = map (view: view.adapter) (
      terminal_views (
        preferred_machine {
          alice.applications.terminal = desktop_terminal;
        }
        // {
          flavors = {
            default_flavor = "desktop";
            desktop.startup.kernel.adapter = "linux";
          };
        }
      )
    );
    expectation = [ "kitty" ];
  }
  {
    name =
      "the entries of a role with entries are bound by their names, "
      + "and the collection of the entry of a user wins";
    outcome =
      let
        editor_instance =
          instance: instance.directory == "flavors/applications/editors";
        editor_view = instance: {
          inherit (instance) text collection;
          adapter = instance.adapter.name;
        };
        editor_machine = preferred_machine {
          alice.applications.editors = {
            default_editor = "zed";
            zed.adapter = "zed";
          };
        };
        machine_editors = editor_machine // {
          flavors = editor_machine.flavors // {
            desktop = editor_machine.flavors.desktop // {
              applications = editor_machine.flavors.desktop.applications // {
                editors.neovim.adapter = "neovim";
              };
            };
          };
        };
        inherit (binding_check machine_editors) instances;
      in
      map editor_view (filter editor_instance instances);
    expectation = [
      {
        text = "preferences.alice.flavors.desktop.applications.editors.neovim";
        collection.default_editor = "zed";
        adapter = "neovim";
      }
      {
        text = "preferences.alice.flavors.desktop.applications.editors.zed";
        collection.default_editor = "zed";
        adapter = "zed";
      }
    ];
  }
]
