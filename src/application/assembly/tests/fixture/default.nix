{ module_system }:
let
  inherit (builtins)
    attrNames
    concatMap
    groupBy
    mapAttrs
    ;
  inherit (module_system)
    adapter
    cardinality
    cost
    marker
    port
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (tree) ports;
  theme_reference = ports.flavors.appearance.theme;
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
  theme_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.activation;
    markers = [ role_marker ];
    interface = structure "theme interface" {
      variant_name = field type.text { };
    };
  };
  terminal_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.activation;
    markers = [ role_marker ];
    dependencies.theme = type.option (type.adapter theme_reference);
    interface = structure "terminal interface" {
      theme_name = field type.text { };
    };
  };
  greeter_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.activation;
    markers = [ machine_marker ];
    dependencies.terminals = type.map (
      type.adapter ports.flavors.applications.terminal
    );
    interface = structure "greeter interface" {
      user_names = list_field type.text;
    };
  };
  services_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.activation;
    markers = [ machine_marker ];
    interface = structure "services interface" {
      user_files = field (type.map (type.list type.text)) { };
    };
  };
  archive_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.activation;
    markers = [ machine_marker ];
    interface = structure "archive interface" {
      user_files = field (type.map (type.list type.text)) { };
    };
  };
  home = structure "home" {
    files = list_field type.text;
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
  catppuccin = adapter {
    port = ports.flavors.appearance.theme;
    name = "catppuccin";
    settings = structure "catppuccin" {
      variant_name = field type.text { default = "mocha"; };
    };
    implementation =
      { settings, ... }:
      {
        interface = { inherit (settings) variant_name; };
      };
  };
  kitty = adapter {
    port = ports.flavors.applications.terminal;
    name = "kitty";
    kernel_interfaces = [ "fixture_system" ];
    realizations = [ "home" ];
    implementation =
      { dependencies, entries, ... }:
      {
        interface.theme_name =
          let
            inherit (dependencies.theme) variant_name;
          in
          "${entries.user}:${variant_name}";
        interface.realization.home = [
          { files = [ ".config/kitty/kitty.conf" ]; }
        ];
      };
  };
  home_files = offers: concatMap (offer: offer.value.files) offers;
  user_name = offer: offer.entry_names.user;
  flavor_user_name =
    offer: "${offer.entry_names.flavor}.${offer.entry_names.user}";
  homes = type.realizations "home" home;
  tape = adapter {
    port = ports.system.archive;
    name = "tape";
    kernel_interfaces = [ "fixture_system" ];
    dependencies = { inherit homes; };
    implementation =
      { dependencies, ... }:
      {
        interface.user_files = mapAttrs (_: home_files) (
          groupBy flavor_user_name dependencies.homes
        );
      };
  };
  runner = adapter {
    port = ports.flavors.session.services;
    name = "runner";
    kernel_interfaces = [ "fixture_system" ];
    dependencies = { inherit homes; };
    implementation =
      { dependencies, ... }:
      {
        interface.user_files = mapAttrs (_: home_files) (
          groupBy user_name dependencies.homes
        );
      };
  };
  greetd = adapter {
    port = ports.flavors.session.greeter;
    name = "greetd";
    implementation =
      { dependencies, ... }:
      {
        interface.user_names = attrNames dependencies.terminals;
      };
  };
  tree = module_system.tree (scope {
    system = scope {
      users = directory users_port { };
      archive = directory archive_port {
        tape = directory tape { };
      };
    };
    flavors = directory flavors_port {
      appearance = scope {
        theme = directory theme_port {
          catppuccin = directory catppuccin { };
        };
      };
      applications = scope {
        terminal = directory terminal_port {
          kitty = directory kitty { };
        };
      };
      session = scope {
        greeter = directory greeter_port {
          greetd = directory greetd { };
        };
        services = directory services_port {
          runner = directory runner { };
        };
      };
    };
    preferences = directory preferences_port { };
  });
in
{
  inherit tree;
  machine = {
    system = {
      users.accounts = {
        alice = { };
        bob = { };
      };
      archive.adapter = "tape";
    };
    flavors = {
      default_flavor = "desktop";
      desktop = {
        appearance.theme.adapter = "catppuccin";
        applications.terminal.adapter = "kitty";
        session = {
          greeter.adapter = "greetd";
          services.adapter = "runner";
        };
      };
    };
    preferences.alice.appearance.theme.adapters.catppuccin = {
      variant_name = "latte";
    };
  };
}
