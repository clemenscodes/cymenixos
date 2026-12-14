{ module_system }:
let
  inherit (module_system)
    adapter
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (builtins) attrNames concatStringsSep;
  inherit (structure) field list_field;
  inherit (tree) ports;
  directory = declaration: children: {
    inherit declaration children;
    description = null;
  };
  described = text: value: value // { description = text; };
  scope = directory null;
  bootloader_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.migration;
    dependencies = {
      kernels = type.map (type.adapter ports.flavors.startup.kernel);
      flavors = type.collection ports.flavors;
    };
    settings = structure "bootloader" {
      menu_timeout = field type.integer { default = 5; };
    };
    interface = structure "bootloader interface" {
      menu = field type.text { };
    };
  };
  grub = adapter {
    port = ports.system.startup.bootloader;
    name = "grub";
    kernel_interfaces = [ "fixture_system" ];
    realizations = [ "init" ];
    implementation =
      {
        node,
        dependencies,
        ...
      }:
      {
        interface.menu = concatStringsSep " " (
          [
            "timeout=${toString node.menu_timeout}"
            "default=${dependencies.flavors.settings.default_flavor}"
          ]
          ++ map (flavor: "${flavor}:${dependencies.kernels.${flavor}.image}") (
            attrNames dependencies.kernels
          )
        );
        interface.realization.init = [ { program = "grub-menu-writer"; } ];
      };
  };
  flavors_port = port {
    adapters = cardinality.multiple "flavor";
    adapter_cost = cost.reboot;
    collection = structure "flavors" {
      default_flavor = field type.entry { };
    };
  };
  kernel_port = port {
    adapters = cardinality.required;
    adapter_cost = cost.reboot;
    settings = structure "kernel" {
      version = field type.text { default = "6.18"; };
    };
    interface = structure "kernel interface" {
      image = field type.text { };
    };
  };
  kernel =
    name: prefix:
    adapter {
      port = ports.flavors.startup.kernel;
      inherit name;
      implementation = { node, ... }: {
        interface.image = "${prefix}-${node.version}";
      };
    };
  init_offer = structure "init offer" {
    program = field type.text { };
  };
  init_port = port {
    adapters = cardinality.required;
    adapter_cost = cost.reboot;
    dependencies = {
      kernel = type.adapter ports.flavors.startup.kernel;
    };
    interface = structure "init interface" {
      programs = field (type.list type.text) { };
      kernel_image = field type.text { };
      flavor = field type.text { };
    };
  };
  runit = adapter {
    port = ports.flavors.startup.init;
    name = "runit";
    kernel_interfaces = [ "fixture_system" ];
    dependencies.realizations.init = type.realizations "init" init_offer;
    implementation =
      {
        dependencies,
        entries,
        ...
      }:
      {
        interface = {
          programs = map (offer: offer.value.program) dependencies.realizations.init;
          kernel_image = dependencies.kernel.image;
          inherit (entries) flavor;
        };
      };
  };
  editors_port = port {
    adapters = cardinality.multiple "editor";
    adapter_cost = cost.activation;
    collection = structure "editors" {
      default_editor = field (type.option type.entry) { default = null; };
    };
    interface = structure "editor interface" {
      command = field type.text { };
      default = field type.boolean { };
    };
  };
  editor =
    name:
    adapter {
      port = ports.system.text.editors;
      inherit name;
      settings = structure name {
        arguments = list_field type.text;
      };
      implementation =
        {
          settings,
          collection,
          entries,
          ...
        }:
        {
          interface = {
            command = concatStringsSep " " ([ name ] ++ settings.arguments);
            default = collection.default_editor == entries.editor;
          };
        };
    };
  root = scope {
    system = scope {
      startup = scope {
        bootloader = described "The bootloader." (
          directory bootloader_port { grub = described "GRUB." (directory grub { }); }
        );
      };
      text = scope {
        editors = directory editors_port {
          zed = directory (editor "zed") { };
          neovim = directory (editor "neovim") { };
        };
      };
    };
    flavors = directory flavors_port {
      startup = scope {
        kernel = directory kernel_port {
          linux = directory (kernel "linux" "vmlinuz") { };
          cachyos = directory (kernel "cachyos" "cachyos") { };
        };
        init = directory init_port { runit = directory runit { }; };
      };
    };
  };
  tree = module_system.tree root;
in
{
  inherit
    directory
    scope
    root
    tree
    bootloader_port
    kernel_port
    grub
    runit
    ;
  machine = {
    system.startup.bootloader = {
      adapter = "grub";
      menu_timeout = 3;
    };
    flavors = {
      default_flavor = "desktop";
      desktop.startup = {
        kernel.adapter = "linux";
        init.adapter = "runit";
      };
      gaming.startup = {
        kernel = {
          adapter = "cachyos";
          version = "6.19";
        };
        init.adapter = "runit";
      };
    };
  };
  editors = {
    system.text.editors = {
      default_editor = "neovim";
      zed = {
        adapter = "zed";
        adapters.zed.arguments = [ "--wait" ];
      };
      neovim.adapter = "neovim";
    };
  };
}
