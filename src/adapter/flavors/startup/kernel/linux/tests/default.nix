{ core, platform }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    elemAt
    map
    match
    parseDrvName
    ;
  inherit (core.module_system) filling type;
  adapter = platform.tree.nodes."flavors/startup/kernel".adapters.linux;
  image_pattern = "/nix/store/[a-z0-9]+-linux-[0-9.]+/bzImage";
  settings_for =
    value:
    filling {
      type = adapter.settings;
      inherit value;
    };
  settings_errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
  stated = settings_for {
    parameters = [ "quiet" ];
    modules.start = [ "virtio_pci" ];
    tunables."vm.swappiness" = "10";
  };
  contributions = [
    {
      parameters = [ "console=ttyS0" ];
      blacklisted_modules = [ "nouveau" ];
    }
  ];
  outcome = adapter.implementation {
    settings = stated;
    inherit contributions;
  };
  bare = adapter.implementation {
    settings = settings_for { };
    contributions = [ ];
  };
  hierarchy = result: (elemAt result.contributions 0).value;
  contributed_tunable = adapter.implementation {
    settings = settings_for { };
    contributions = [
      { tunables."net.netfilter.nf_conntrack_tcp_be_liberal" = "1"; }
    ];
  };
  tunable_source =
    result: (elemAt (hierarchy result).configuration_files 1).source;
  describe_step = step: {
    inherit (step) name predecessors;
    program = baseNameOf step.invocation.program;
    arguments = map (argument: argument.text) step.invocation.arguments;
  };
in
[
  {
    name = "the kernel uses the package linux by default";
    outcome = (parseDrvName (settings_for { }).package.name).name;
    expectation = "linux";
  }
  {
    name = "a kernel states no parameter, module or tunable by default";
    outcome = removeAttrs (settings_for { }) [ "package" ];
    expectation = {
      parameters = [ ];
      modules = {
        packages = [ ];
        start = [ ];
        configuration = "";
      };
      tunables = { };
    };
  }
  {
    name = "a tunable that is a number is no text";
    outcome = settings_errors { tunables."vm.swappiness" = 10; };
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
    name = "the kernel contributes to the hierarchy alone";
    outcome = map (
      contribution: concatStringsSep "." contribution.receiver.path
    ) outcome.contributions;
    expectation = [ "flavors.base.hierarchy" ];
  }
  {
    name = "the parameters of the kernel follow its settings and contributions";
    outcome = outcome.interface.parameters;
    expectation = [
      "quiet"
      "console=ttyS0"
    ];
  }
  {
    name = "the image of the kernel is the bzImage of its package";
    outcome = match image_pattern outcome.interface.image;
    expectation = [ ];
  }
  {
    name = "the kernel places its two configuration files below the etc";
    outcome = map (file: file.path) (hierarchy outcome).configuration_files;
    expectation = [
      "/etc/modprobe.d/machine.conf"
      "/etc/sysctl.d/machine.conf"
    ];
  }
  {
    name = "a kernel with a module to start loads it after the activation";
    outcome = map describe_step (hierarchy outcome).steps.start;
    expectation = [
      {
        name = "kernel_modules";
        program = "modprobe";
        arguments = [
          "--all"
          "virtio_pci"
        ];
        predecessors = [ "activation" ];
      }
    ];
  }
  {
    name = "a kernel with a tunable loads the tunables after the activation";
    outcome = map describe_step (hierarchy outcome).steps.transition;
    expectation = [
      {
        name = "kernel_tunables";
        program = "sysctl";
        arguments = [ "--load=/etc/sysctl.d/machine.conf" ];
        predecessors = [ "activation" ];
      }
    ];
  }
  {
    name = "a kernel without a module to start has no step to start";
    outcome = (hierarchy bare).steps.start;
    expectation = [ ];
  }
  {
    name = "a tunable another port contributes loads the tunables as well";
    outcome = map describe_step (hierarchy contributed_tunable).steps.transition;
    expectation = [
      {
        name = "kernel_tunables";
        program = "sysctl";
        arguments = [ "--load=/etc/sysctl.d/machine.conf" ];
        predecessors = [ "activation" ];
      }
    ];
  }
  {
    name = "a contributed tunable changes the file of the tunables";
    outcome = tunable_source bare != tunable_source contributed_tunable;
    expectation = true;
  }
  {
    name = "a kernel without a tunable has no step of the transition";
    outcome = (hierarchy bare).steps.transition;
    expectation = [ ];
  }
  {
    name = "a blacklisted module changes the file of the modules";
    outcome =
      (elemAt (hierarchy outcome).configuration_files 0).source
      == (elemAt (hierarchy bare).configuration_files 0).source;
    expectation = false;
  }
]
