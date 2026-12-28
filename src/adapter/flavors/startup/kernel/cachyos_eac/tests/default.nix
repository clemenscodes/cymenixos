{ cymenixos, ... }:
let
  inherit (builtins) map;
  inherit (cymenixos) filling type;
  kernel_node = cymenixos.tree.nodes."flavors/startup/kernel";
  adapter = kernel_node.adapters.cachyos_eac;
  adapter_settings =
    value:
    filling {
      type = adapter.settings;
      inherit value;
    };
  port_node =
    value:
    filling {
      type = kernel_node.port.settings;
      inherit value;
    };
  console_work.parameters = [ "console=ttyS0" ];
  received_parameters =
    offers: settings_value:
    (adapter.implementation {
      entries.flavor = "eac";
      node = port_node { parameters = [ "quiet" ]; };
      settings = adapter_settings settings_value;
      dependencies.realizations.drivers = offers;
    }).interface.parameters;
  parameters = received_parameters [ console_offer ];
  console_offer = {
    path = [ "provider" ];
    entry_names = { };
    value = console_work;
  };
  eac_parameters = [
    "lockdown=integrity"
    "iommu.passthrough=0"
    "lsm=landlock,lockdown,yama,integrity,bpf"
    "module.sig_enforce=1"
    "sysctl.kernel.kexec_load_disabled=1"
  ];
in
[
  {
    name = "the kernel of CachyOS offers the channels root, boot and kernel of linux";
    outcome = {
      inherit (adapter) realizations kernel_interfaces;
    };
    expectation = {
      realizations = [
        "root"
        "boot"
        "kernel"
      ];
      kernel_interfaces = [ "linux" ];
    };
  }
  {
    name = "the kernel of CachyOS states no parameter and the modules of Linux by default";
    outcome = adapter_settings { };
    expectation = {
      parameters = [ ];
      modules = {
        start = [ ];
        configuration = "";
        refusals = [ "snd_pcsp" ];
      };
    };
  }
  {
    name =
      "the kernel retains every line of a program, then names what EAC requires, then follows"
      + " its port and its offers";
    outcome = parameters { };
    expectation = [
      "printk.devkmsg=on"
    ]
    ++ eac_parameters
    ++ [
      "quiet"
      "console=ttyS0"
    ];
  }
  {
    name = "a declared parameter of the adapter precedes those that EAC requires";
    outcome = parameters { parameters = [ "loglevel=7" ]; };
    expectation = [
      "printk.devkmsg=on"
      "loglevel=7"
    ]
    ++ eac_parameters
    ++ [
      "quiet"
      "console=ttyS0"
    ];
  }
  {
    name = "a parameter of the adapter that is no text is a type mismatch";
    outcome = map (entry: entry.variant) (
      type.errors {
        type = adapter.settings;
        value.parameters = [ 7 ];
      }
    );
    expectation = [ "type_mismatch" ];
  }
]
