{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    elemAt
    filter
    head
    map
    match
    parseDrvName
    ;
  inherit (cymenixos) filling type;
  kernel_node = cymenixos.tree.nodes."flavors/startup/kernel";
  adapter = kernel_node.adapters.linux;
  image_pattern = "/nix/store/[a-z0-9]+-linux-image-[0-9.]+/bzImage";
  settings_for =
    value:
    filling {
      type = adapter.settings;
      inherit value;
    };
  node_for =
    value:
    filling {
      type = kernel_node.port.settings;
      inherit value;
    };
  type_errors =
    structure: value:
    map (entry: entry.variant) (
      type.errors {
        type = structure;
        inherit value;
      }
    );
  settings_errors = type_errors adapter.settings;
  node_errors = type_errors kernel_node.port.settings;
  stated = node_for {
    parameters = [ "quiet" ];
    tunables."vm.swappiness" = "10";
  };
  driver_offer = value: {
    path = [ "provider" ];
    entry_names = { };
    inherit value;
  };
  driver_values = [
    {
      parameters = [ "console=ttyS0" ];
      modules = {
        refusals = [ "nouveau" ];
        start = [ "nvidia_uvm" ];
        configuration = [ "softdep nvidia post: nvidia-uvm" ];
      };
    }
  ];
  outcome = adapter.implementation {
    entries.flavor = "desktop";
    node = stated;
    settings = settings_for { modules.start = [ "virtio_pci" ]; };
    dependencies.realizations.drivers = map driver_offer driver_values;
  };
  bare = adapter.implementation {
    entries.flavor = "desktop";
    node = node_for { };
    settings = settings_for { };
    dependencies.realizations.drivers = [ ];
  };
  root_work = result: head result.interface.realization.root;
  kernel_work = head outcome.interface.realization.kernel;
  channel_presence = result: name: result.interface.realization.${name} != [ ];
  offered_channels =
    result: filter (channel_presence result) adapter.realizations;
  offered_tunable = adapter.implementation {
    entries.flavor = "desktop";
    node = node_for { };
    settings = settings_for { };
    dependencies.realizations.drivers = map driver_offer [
      { tunables."net.netfilter.nf_conntrack_tcp_be_liberal" = "1"; }
    ];
  };
  tunable_source =
    result: (elemAt (root_work result).configuration_files 1).source;
  invocation_description = invocation: {
    program = baseNameOf invocation.program;
    arguments = map (argument: argument.text) invocation.arguments;
  };
in
[
  {
    name = "the kernel uses the package linux by default";
    outcome = (parseDrvName (settings_for { }).package.name).name;
    expectation = "linux";
  }
  {
    name = "the adapter states no package of modules and no module to start by default";
    outcome = removeAttrs (settings_for { }) [ "package" ];
    expectation.modules = {
      packages = [ ];
      start = [ ];
      configuration = "";
      refusals = [ "snd_pcsp" ];
    };
  }
  {
    name = "a kernel states no parameter, tunable or firmware entry by default";
    outcome = node_for { };
    expectation = {
      firmware_entry = false;
      parameters = [ ];
      tunables = { };
    };
  }
  {
    name = "the parameters and the tunables belong to the port, never to the adapter";
    outcome = settings_errors { parameters = [ "quiet" ]; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the modules of Linux belong to the adapter, never to the port";
    outcome = node_errors { modules.start = [ "virtio_pci" ]; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a tunable that is a number is no text";
    outcome = node_errors { tunables."vm.swappiness" = 10; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a module to start that is a number is no text";
    outcome = settings_errors { modules.start = [ 1 ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a package of modules that is text is no derivation";
    outcome = settings_errors { modules.packages = [ "zfs" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting the kernel does not declare is refused";
    outcome = settings_errors { firmware = [ ]; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the kernel offers the channels root, boot and kernel of linux";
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
    name = "the kernel offers the channels root and kernel without a firmware entry";
    outcome = offered_channels outcome;
    expectation = [
      "root"
      "kernel"
    ];
  }
  {
    name = "the kernel offers the tree of its modules in the channel kernel alone";
    outcome = {
      interface = outcome.interface ? modules;
      channel = [ kernel_work.modules ] == (root_work outcome).programs;
    };
    expectation = {
      interface = false;
      channel = true;
    };
  }
  {
    name = "the kernel retains every line of a program, then follows its settings and offers";
    outcome = outcome.interface.parameters;
    expectation = [
      "printk.devkmsg=on"
      "quiet"
      "console=ttyS0"
    ];
  }
  {
    name =
      "the image of the kernel is the bzImage of its package, rebuilt with"
      + " the certificate of every module";
    outcome = match image_pattern outcome.interface.image;
    expectation = [ ];
  }
  {
    name = "the kernel writes its two configuration files below the etc";
    outcome = map (file: file.path) (root_work outcome).configuration_files;
    expectation = [
      "/etc/modprobe.d/machine.conf"
      "/etc/sysctl.d/machine.conf"
    ];
  }
  {
    name =
      "a kernel loads its modules to start and those of every provider"
      + " in the start of the activation";
    outcome = map invocation_description (root_work outcome).phases.start;
    expectation = [
      {
        program = "modprobe";
        arguments = [
          "--all"
          "virtio_pci"
          "nvidia_uvm"
        ];
      }
    ];
  }
  {
    name = "a driver that does not load never ends the start";
    outcome =
      map (invocation: invocation.necessity)
        (root_work outcome).phases.start;
    expectation = [ "none" ];
  }
  {
    name = "a kernel with a tunable loads the tunables in the transition";
    outcome = map invocation_description (root_work outcome).phases.transition;
    expectation = [
      {
        program = "sysctl";
        arguments = [
          "--quiet"
          "--load=/etc/sysctl.d/machine.conf"
        ];
      }
    ];
  }
  {
    name = "a kernel without a module to start invokes nothing in the start";
    outcome = (root_work bare).phases.start;
    expectation = [ ];
  }
  {
    name = "a tunable another port offers loads the tunables as well";
    outcome = map invocation_description (root_work offered_tunable)
    .phases.transition;
    expectation = [
      {
        program = "sysctl";
        arguments = [
          "--quiet"
          "--load=/etc/sysctl.d/machine.conf"
        ];
      }
    ];
  }
  {
    name = "a offered tunable changes the file of the tunables";
    outcome = tunable_source bare != tunable_source offered_tunable;
    expectation = true;
  }
  {
    name = "a kernel without a tunable invokes nothing in the transition";
    outcome = (root_work bare).phases.transition;
    expectation = [ ];
  }
  {
    name = "the kernel refuses snd_pcsp by default, the second driver of the speaker beside pcspkr";
    outcome = (settings_for { }).modules.refusals;
    expectation = [ "snd_pcsp" ];
  }
  {
    name = "a blacklisted module changes the file of the modules";
    outcome =
      (elemAt (root_work outcome).configuration_files 0).source
      == (elemAt (root_work bare).configuration_files 0).source;
    expectation = false;
  }
  {
    name = "a kernel without a firmware entry hands nothing to the bootloader";
    outcome = bare.interface.realization.boot;
    expectation = [ ];
  }
  {
    name = "a kernel with a firmware entry hands the name of its flavor to the bootloader";
    outcome =
      let
        entered = adapter.implementation {
          entries.flavor = "eac";
          node = node_for { firmware_entry = true; };
          settings = settings_for { };
          dependencies.realizations.drivers = [ ];
        };
      in
      entered.interface.realization.boot;
    expectation = [ { firmware_entries = [ "eac" ]; } ];
  }
]
