{ cymenixos, ... }:
let
  inherit (builtins)
    filter
    head
    match
    ;
  inherit (cymenixos) filling process type;
  node = cymenixos.tree.nodes."flavors/virtualization/hypervisor";
  inherit (node.adapters) libvirt;
  outcome =
    {
      hypervisor ? { },
      settings ? { },
      hooks ? [ ],
    }:
    libvirt.implementation {
      node = filling {
        type = node.port.settings;
        value = hypervisor;
      };
      settings = filling {
        type = libvirt.settings;
        value = settings;
      };
      dependencies = { };
      contributions = [
        (filling {
          type = node.port.reception.structure;
          value = { inherit hooks; };
        })
      ];
      collection = { };
      entries = {
        flavor = "desktop";
        adapter = "libvirt";
      };
      manifest = { };
      context = { };
    };
  machine.hypervisor.authority = "machine";
  bare_guests.guests = {
    trusted_platform_module = "absence";
    directory_sharing = "absence";
    device_redirection = "absence";
  };
  receiver_key = contribution: contribution.receiver.key;
  receiver_keys = arguments: map receiver_key (outcome arguments).contributions;
  port_key = key: "flavors.(flavor).${key}";
  received_value =
    arguments: key:
    let
      receiver_match = contribution: contribution.receiver.key == port_key key;
      received = filter receiver_match (outcome arguments).contributions;
    in
    (head received).value;
  hierarchy = arguments: received_value arguments "base.hierarchy";
  store_name = path: head (match "/nix/store/[a-z0-9]+-([^/]*).*" "${path}");
  store_name_or_path =
    path:
    let
      store_match = match "/nix/store/[a-z0-9]+-([^/]*).*" path;
    in
    if store_match == null then path else head store_match;
  package_name =
    path:
    let
      name = store_name path;
      versioned = match "(.*)-[0-9][^-]*" name;
    in
    if versioned == null then name else head versioned;
  package_file = path: head (match "/nix/store/[a-z0-9]+-[^/]*(.*)" "${path}");
  service_record = service: {
    inherit (service) name;
    package = package_name service.invocation.program;
    file = package_file service.invocation.program;
    inherit (service.invocation) environment;
  };
  helper_record = program: {
    inherit (program) path mode capabilities;
    package = package_name program.source;
  };
  program_name = program: program.pname;
  bare_arguments.hypervisor = bare_guests;
  bare_hierarchy = hierarchy bare_arguments;
  bare_authorization = received_value bare_arguments "security.authorization";
  machine_hierarchy = hierarchy machine;
  lighting_hook = {
    name = "lighting";
    devices = [ "0000:03:00.0" ];
    start = process.invocation "/usr/bin/lighting" [ "pause" ];
    stop = null;
  };
  hooked_machine = machine // {
    hooks = [ lighting_hook ];
  };
  hook_file =
    arguments:
    let
      path_match = file: file.path == "/var/lib/libvirt/hooks/qemu";
      files = (hierarchy arguments).configuration_files;
    in
    head (filter path_match files);
  hook_error = {
    expectation = "the authority of the machine, whose hypervisor runs hooks";
    finding = "the authority of the account and hooks of other ports";
  };
  hook_record = file: {
    inherit (file) mode;
    package = package_name file.source;
    file = package_file file.source;
  };
  account_hierarchy = hierarchy { };
  machine_services = (received_value machine "startup.init").services;
  machine_authorization = received_value machine "security.authorization";
  transition_step = head machine_hierarchy.steps.transition;
  need_summary = need: {
    identity = need.principal.name;
    kind = need.resource.kind.name;
    inherit (need) actions mechanisms;
  };
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = libvirt.settings;
        inherit value;
      }
    );
in
[
  {
    name = "libvirt of the accounts starts no service of the machine";
    outcome = receiver_keys { };
    expectation = [
      "flavors.(flavor).security.authorization"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "a hypervisor offers its emulator, a module, sharing and devices";
    outcome = {
      programs = map program_name account_hierarchy.programs;
      helpers = map helper_record account_hierarchy.privileged_programs;
      authorization =
        map package_name
          (received_value { } "security.authorization").providers;
    };
    expectation = {
      programs = [
        "libvirt"
        "qemu"
        "swtpm"
        "virtiofsd"
      ];
      helpers = [
        {
          path = "/usr/bin/spice-client-glib-usb-acl-helper";
          mode = "0755";
          capabilities = "cap_fowner+ep";
          package = "spice-glib";
        }
      ];
      authorization = [ "spice-glib" ];
    };
  }
  {
    name = "guests without offers receive the emulator alone";
    outcome = {
      programs = map program_name bare_hierarchy.programs;
      inherit (bare_hierarchy) privileged_programs;
      inherit (bare_authorization) providers;
    };
    expectation = {
      programs = [
        "libvirt"
        "qemu"
      ];
      privileged_programs = [ ];
      providers = [ ];
    };
  }
  {
    name = "libvirt of the accounts states no error";
    outcome = (outcome { }).errors or [ ];
    expectation = [ ];
  }
  {
    name = "libvirt of the machine keeps no acknowledgement beside the grants";
    outcome = (outcome machine).errors or [ ];
    expectation = [ ];
  }
  {
    name = "the daemons of the machine find the emulator in the hierarchy";
    outcome = map service_record machine_services;
    expectation = [
      {
        name = "libvirtd";
        package = "libvirt";
        file = "/sbin/libvirtd";
        environment.PATH = "/usr/bin";
      }
      {
        name = "virtlogd";
        package = "libvirt";
        file = "/sbin/virtlogd";
        environment.PATH = "/usr/bin";
      }
    ];
  }
  {
    name = "the grants of the authorization alone administer the hypervisor";
    outcome = {
      inherit (machine_hierarchy) groups;
      providers = map package_name machine_authorization.providers;
    };
    expectation = {
      groups = [ "kvm" ];
      providers = [
        "libvirt"
        "spice-glib"
      ];
    };
  }
  {
    name = "the emulator of the machine runs as an account of the group kvm";
    outcome = machine_hierarchy.service_accounts;
    expectation = [
      {
        name = "qemu-libvirtd";
        groups = [ "kvm" ];
      }
    ];
  }
  {
    name = "the daemon of the machine reads its configuration from its state";
    outcome = map (file: file.path) machine_hierarchy.configuration_files;
    expectation = [
      "/var/lib/libvirt/libvirtd.conf"
      "/var/lib/libvirt/qemu.conf"
      "/var/lib/libvirt/network.conf"
      "/var/lib/libvirt/hooks/qemu"
    ];
  }
  {
    name = "the descriptions of firmware and backends name paths of the FHS";
    outcome = map (link: {
      inherit (link) path;
      target = store_name_or_path link.target;
    }) account_hierarchy.links;
    expectation = [
      {
        path = "/var/lib/qemu/firmware";
        target = "qemu-firmware-descriptors";
      }
      {
        path = "/var/lib/qemu/vhost-user";
        target = "/usr/share/qemu/vhost-user";
      }
    ];
  }
  {
    name = "the descriptions of the firmware follow the emulator";
    outcome =
      let
        firmware_target = arguments: (head (hierarchy arguments).links).target;
        emulator_settings.settings.emulator.package = cymenixos.packages.qemu_kvm;
      in
      firmware_target { } != firmware_target emulator_settings;
    expectation = true;
  }
  {
    name = "every activation places the definitions the machine lacks";
    outcome = {
      inherit (transition_step) name predecessors;
      package = package_name transition_step.invocation.program;
      arguments = map package_name (
        map (argument: argument.text) transition_step.invocation.arguments
      );
    };
    expectation = {
      name = "libvirt_definitions";
      predecessors = [ "activation" ];
      package = "libvirt-definitions";
      arguments = [ "libvirt" ];
    };
  }
  {
    name = "the hypervisor of the machine runs the hooks of other ports";
    outcome = hook_record (hook_file hooked_machine);
    expectation = {
      mode = "0755";
      package = "libvirt-guest-hooks";
      file = "/bin/libvirt-guest-hooks";
    };
  }
  {
    name = "every hook a port contributes changes the hook of libvirt";
    outcome = (hook_file machine).source != (hook_file hooked_machine).source;
    expectation = true;
  }
  {
    name = "the hooks of the machine are no error";
    outcome = (outcome hooked_machine).errors or [ ];
    expectation = [ ];
  }
  {
    name = "a hypervisor of the accounts refuses the hooks of other ports";
    outcome = (outcome { hooks = [ lighting_hook ]; }).errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "authority" ];
        inherit (hook_error) expectation finding;
      }
    ];
  }
  {
    name = "the firewall admits addresses and names for the guests on virbr0";
    outcome = (received_value machine "network.protection.firewall").bridges;
    expectation = [ "virbr0" ];
  }
  {
    name = "an acknowledgement in the settings of libvirt is refused";
    outcome = setting_variants {
      acknowledgements.hypervisor.administer = "machine_authority";
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "the emulator of the machine needs the hardware virtualization from the authorization";
    outcome = map need_summary machine_authorization.needs;
    expectation = [
      {
        identity = "qemu-libvirtd";
        kind = "hardware_virtualization";
        actions = [ "use" ];
        mechanisms = [ "group" ];
      }
    ];
  }
  {
    name = "an emulator that is a text is refused";
    outcome = setting_variants { emulator.package = "qemu"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting that libvirt does not declare is refused";
    outcome = setting_variants { firewall_backend = "nftables"; };
    expectation = [ "field_excess" ];
  }
]
