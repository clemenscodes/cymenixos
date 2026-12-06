{ module_system }:
let
  inherit (module_system)
    adapter
    cardinality
    cost
    marker
    port
    structure
    type
    ;
  inherit (structure) field;
  inherit (tree) ports;
  directory = declaration: children: {
    inherit declaration children;
    description = null;
  };
  scope = directory null;
  role_marker = marker "role";
  machine_marker = marker "machine";
  users_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.migration;
    markers = [ machine_marker ];
    settings = structure "users" {
      accounts = field (type.map (structure "account" { })) { default = { }; };
    };
  };
  flavors_port = port {
    adapters = cardinality.multiple "flavor";
    adapter_cost = cost.reboot;
    markers = [ machine_marker ];
    collection = structure "flavors" {
      default_flavor = field type.entry { };
    };
  };
  kernel_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.reboot;
    markers = [ machine_marker ];
  };
  terminal_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.activation;
    markers = [ role_marker ];
  };
  editors_port = port {
    adapters = cardinality.multiple "editor";
    adapter_cost = cost.activation;
    markers = [ role_marker ];
    collection = structure "editors" {
      default_editor = field (type.option type.entry) { default = null; };
    };
  };
  editor_adapter =
    name:
    adapter {
      port = ports.flavors.applications.editors;
      inherit name;
      implementation = _: { };
    };
  preferences_port = port {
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
  };
  terminal_adapter =
    name: settings:
    adapter {
      port = ports.flavors.applications.terminal;
      inherit name settings;
      implementation = _: { };
    };
  kitty_settings = structure "kitty" {
    socket = field type.text { default = "unix:/tmp/kitty"; };
    shell = field type.text { default = "."; };
  };
  alacritty_settings = structure "alacritty" {
    font = field type.text { };
  };
  alacritty = terminal_adapter "alacritty" alacritty_settings;
  linux = adapter {
    port = ports.flavors.startup.kernel;
    name = "linux";
    implementation = _: { };
  };
  tree = module_system.tree (scope {
    system = scope {
      users = directory users_port { };
    };
    flavors = directory flavors_port {
      startup = scope {
        kernel = directory kernel_port {
          linux = directory linux { };
        };
      };
      applications = scope {
        terminal = directory terminal_port {
          kitty = directory (terminal_adapter "kitty" kitty_settings) { };
          alacritty = directory alacritty { };
        };
        editors = directory editors_port {
          zed = directory (editor_adapter "zed") { };
          neovim = directory (editor_adapter "neovim") { };
        };
      };
    };
    preferences = directory preferences_port { };
  });
in
{
  inherit tree;
  machine = {
    system.users.accounts.alice = { };
    flavors = {
      default_flavor = "desktop";
      desktop = {
        startup.kernel.adapter = "linux";
        applications.terminal = {
          adapter = "kitty";
          adapters.kitty.shell = "zsh";
        };
      };
    };
  };
}
