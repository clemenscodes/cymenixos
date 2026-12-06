{ module_system }:
let
  inherit (builtins) filter head;
  inherit (module_system) reference structure type;
  inherit (structure) field;
  fixture = import ../../tree/tests/fixture { inherit module_system; };
  host = structure "host" { };
  package_manager = structure "package manager" {
    included_files = structure.list_field type.text;
    machine = field (structure "machine" {
      flake = field (type.option type.text) { default = null; };
      name = field type.text { };
    }) { default = { }; };
  };
  bootloader_presence = node: node.key == "system.startup.bootloader";
  bootloader = head (filter bootloader_presence (reference.offer fixture.tree));
  setting_path = setting: setting.path;
  adapter_name = adapter: adapter.name;
  grub = head bootloader.adapters;
in
[
  {
    name = "a type reads as text, a nested type from the outside in";
    outcome = map reference.type_text [
      type.text
      (type.option type.text)
      (type.list (type.option type.integer))
      (type.enumeration [
        "halt"
        "continuation"
      ])
      host
      (type.map host)
    ];
    expectation = [
      "text"
      "option of text"
      "list of option of integer"
      "one of halt, continuation"
      "host"
      "map of host"
    ];
  }
  {
    name = "a structure unfolds into its leaves with their defaults";
    outcome = reference.setting_records package_manager;
    expectation = [
      {
        path = [ "included_files" ];
        type = "list of text";
        default = [ ];
        required = false;
      }
      {
        path = [
          "machine"
          "flake"
        ];
        type = "option of text";
        default = null;
        required = false;
      }
      {
        path = [
          "machine"
          "name"
        ];
        type = "text";
        default = null;
        required = true;
      }
    ];
  }
  {
    name = "the offer names a port with its description, its settings and its adapters";
    outcome = {
      inherit (bootloader)
        variant
        cardinality
        cost
        description
        ;
      settings = map setting_path bootloader.settings;
      adapters = map adapter_name bootloader.adapters;
    };
    expectation = {
      variant = "port";
      cardinality = "optional";
      cost = "migration";
      description = "The bootloader.";
      settings = [ [ "menu_timeout" ] ];
      adapters = [ "grub" ];
    };
  }
  {
    name = "an adapter of the offer names its description, the ports it needs and those it feeds";
    outcome = {
      inherit (grub) description dependencies receivers;
    };
    expectation = {
      description = "GRUB.";
      dependencies = [
        "flavors.(flavor)"
        "flavors.(flavor).startup.kernel"
      ];
      receivers = [ "flavors.(flavor).startup.init" ];
    };
  }
  {
    name = "the offer leaves out the root of the tree";
    outcome = filter (node: node.path == [ ]) (reference.offer fixture.tree);
    expectation = [ ];
  }
  {
    name = "a machine names every instance of a node with its adapter and the origin of its values";
    outcome =
      let
        bootloader_node = fixture.tree.nodes."system/startup/bootloader";
        instance = menu_timeout: entry: {
          path = [
            "system"
            "startup"
            "bootloader"
          ];
          entry_names.machine = entry;
          inherit (bootloader_node) port;
          adapter = bootloader_node.adapters.grub;
          node = { inherit menu_timeout; };
          settings = { };
        };
        instances = [
          (instance 9 "first")
          (instance 5 "second")
        ];
        machine_bootloader = head (
          filter bootloader_presence (
            reference.machine {
              inherit (fixture) tree;
              inherit instances;
            }
          )
        );
      in
      machine_bootloader.instances;
    expectation = [
      {
        entry_names.machine = "first";
        adapter = "grub";
        values = [
          {
            path = [ "menu_timeout" ];
            owner = "port";
            value = 9;
            origin = "configuration";
          }
        ];
      }
      {
        entry_names.machine = "second";
        adapter = "grub";
        values = [
          {
            path = [ "menu_timeout" ];
            owner = "port";
            value = 5;
            origin = "default";
          }
        ];
      }
    ];
  }
]
