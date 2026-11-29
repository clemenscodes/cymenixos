{module_system}: let
  assembly = import ../. {inherit module_system;};
  fixture = import ./fixture {inherit module_system;};
  inherit (fixture) alpha beta grub linux machine neovim pipewire runit stray_kernel zed;
  configuration_assembly = configuration:
    assembly {
      structure = machine;
      inherit configuration;
    };
  complete_assembly = configuration_assembly {
    bootloader = grub {menu_timeout = 3;};
    kernel = linux {version = "6.18";};
    service_manager = runit {};
    text_editors = [(zed {}) (neovim {}) (zed {})];
  };
  manifest_entry = port_name: builtins.head (builtins.filter (entry: entry.port_name == port_name) complete_assembly.manifest);
in [
  {
    name = "a complete configuration assembles without errors";
    outcome = complete_assembly.errors;
    expectation = [];
  }
  {
    name = "the manifest lists every selected adapter once with every path that selects it";
    outcome =
      map (entry: {
        inherit (entry) port_name adapter_name paths adapter_cost setting_costs;
      })
      complete_assembly.manifest;
    expectation = [
      {
        port_name = "startup.bootloader";
        adapter_name = "grub_bios";
        paths = [["bootloader"]];
        adapter_cost = "migration";
        setting_costs = {menu_timeout = "activation";};
      }
      {
        port_name = "startup.kernel";
        adapter_name = "linux";
        paths = [["kernel"]];
        adapter_cost = "reboot";
        setting_costs = {version = "activation";};
      }
      {
        port_name = "services.service_manager";
        adapter_name = "runit";
        paths = [["service_manager"]];
        adapter_cost = "reboot";
        setting_costs = {};
      }
      {
        port_name = "environment.text_editor";
        adapter_name = "zed";
        paths = [["text_editors" 0] ["text_editors" 2]];
        adapter_cost = "activation";
        setting_costs = {};
      }
      {
        port_name = "environment.text_editor";
        adapter_name = "neovim";
        paths = [["text_editors" 1]];
        adapter_cost = "activation";
        setting_costs = {};
      }
    ];
  }
  {
    name = "an adapter receives the interface of its dependency and its filled settings";
    outcome = complete_assembly.interfaces.${(manifest_entry "startup.bootloader").digest};
    expectation = {menu = "timeout=3 linux=vmlinuz-6.18";};
  }
  {
    name = "a receiver receives the contributions of its contributors";
    outcome = complete_assembly.interfaces.${(manifest_entry "services.service_manager").digest};
    expectation = {programs = ["grub-menu-writer"];};
  }
  {
    name = "a dependency on a single adapter that the configuration lacks is a dependency absence";
    outcome = (configuration_assembly {bootloader = grub {};}).errors;
    expectation = [
      {
        variant = "dependency_absence";
        path = ["bootloader"];
        dependency_name = "kernel";
        port_name = "startup.kernel";
      }
    ];
  }
  {
    name = "a dependency on a single adapter that the configuration selects twice is a dependency excess";
    outcome =
      (configuration_assembly {
        bootloader = grub {};
        kernel = linux {version = "6.18";};
        spare_kernels = [(linux {version = "6.12";})];
        service_manager = runit {};
      }).errors;
    expectation = [
      {
        variant = "dependency_excess";
        path = ["bootloader"];
        dependency_name = "kernel";
        port_name = "startup.kernel";
        count = 2;
      }
    ];
  }
  {
    name = "a setting of the wrong type and an unknown setting are errors at their paths";
    outcome =
      (configuration_assembly {
        bootloader = grub {
          menu_timeout = "3";
          colour = 1;
        };
      }).errors;
    expectation = [
      {
        variant = "unknown_field";
        path = ["bootloader" "colour"];
        structure_name = "startup.bootloader/grub_bios";
      }
      {
        variant = "type_mismatch";
        path = ["bootloader" "menu_timeout"];
        expectation = "an integer";
        finding = "a text";
      }
    ];
  }
  {
    name = "a contribution to a port that is not among the receivers is a receiver absence";
    outcome =
      (configuration_assembly {
        kernel = stray_kernel {};
        service_manager = runit {};
      }).errors;
    expectation = [
      {
        variant = "receiver_absence";
        path = ["kernel" "contributions" 0];
        port_name = "services.service_manager";
      }
    ];
  }
  {
    name = "a contribution is checked against the reception of its receiver";
    outcome =
      (configuration_assembly {
        audio = pipewire {};
        service_manager = runit {};
      }).errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = ["audio" "contributions" 0 "program"];
        expectation = "a text";
        finding = "an integer";
      }
    ];
  }
  {
    name = "adapters that depend on each other are a cycle";
    outcome =
      map (entry: entry.variant)
      (configuration_assembly {
        alpha = alpha {};
        beta = beta {};
      }).errors;
    expectation = ["cycle"];
  }
]
