{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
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
      dependencies.realizations.hypervisor = [
        {
          path = [ "provider" ];
          entry_names = { };
          value = filling {
            type = cymenixos.linux.structures.channels.hypervisor;
            value = { inherit hooks; };
          };
        }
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
    trusted_platform_module = false;
    directory_sharing = false;
    device_redirection = false;
  };
  channel_names =
    arguments:
    let
      inherit ((outcome arguments).interface) realization;
      offer_presence = channel: realization.${channel} != [ ];
    in
    filter offer_presence (attrNames realization);
  received_value =
    arguments: channel: head (outcome arguments).interface.realization.${channel};
  root_work = arguments: received_value arguments "root";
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
  bare_root_work = root_work bare_arguments;
  bare_authorization = received_value bare_arguments "authorization";
  machine_root_work = root_work machine;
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
      files = (root_work arguments).configuration_files;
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
  account_root_work = root_work { };
  machine_services = (received_value machine "services").services;
  machine_authorization = received_value machine "authorization";
  transition_invocation = head machine_root_work.phases.transition;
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
    outcome = channel_names { };
    expectation = [
      "authorization"
      "root"
    ];
  }
  {
    name = "a hypervisor offers its emulator, a module, sharing and devices";
    outcome = {
      programs = map program_name account_root_work.programs;
      helpers = map helper_record account_root_work.privileged_programs;
      authorization = map package_name (received_value { } "authorization").providers;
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
      programs = map program_name bare_root_work.programs;
      inherit (bare_root_work) privileged_programs;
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
    name = "libvirt of the machine retains no acknowledgement beside the grants";
    outcome = (outcome machine).errors or [ ];
    expectation = [ ];
  }
  {
    name = "the daemons of the machine find the emulator in the root";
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
    name = "libvirt realizes the use and the administration of the hypervisor by its actions";
    outcome = {
      machine = machine_authorization.realizations;
      account = (received_value { } "authorization").realizations;
    };
    expectation =
      let
        realizations = [
          {
            resource_name = "hypervisor";
            actions = [ "use" ];
            action_identities = [ "org.libvirt.unix.monitor" ];
          }
          {
            resource_name = "hypervisor";
            actions = [ "administer" ];
            action_identities = [ "org.libvirt.unix.manage" ];
          }
        ];
      in
      {
        machine = realizations;
        account = realizations;
      };
  }
  {
    name = "the grants of the authorization alone administer the hypervisor";
    outcome = {
      inherit (machine_root_work) groups;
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
    outcome = machine_root_work.service_accounts;
    expectation = [
      {
        name = "qemu-libvirtd";
        groups = [ "kvm" ];
      }
    ];
  }
  {
    name = "the daemon of the machine reads its configuration from its state";
    outcome = map (file: file.path) machine_root_work.configuration_files;
    expectation = [
      "/var/lib/libvirt/qemu.conf"
      "/var/lib/libvirt/qemu/networks/default.xml"
      "/var/lib/libvirt/hooks/qemu"
    ];
  }
  {
    name = "the descriptions of firmware and backends name paths of the FHS";
    outcome = map (link: {
      inherit (link) path;
      target = store_name_or_path link.target;
    }) account_root_work.links;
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
        firmware_target = arguments: (head (root_work arguments).links).target;
        emulator_settings.settings.emulator.package = cymenixos.packages.qemu_kvm;
      in
      firmware_target { } != firmware_target emulator_settings;
    expectation = true;
  }
  {
    name = "every transition writes the filters of the package the machine lacks";
    outcome = {
      package = package_name transition_invocation.program;
      arguments = map package_name (
        map (argument: argument.text) transition_invocation.arguments
      );
    };
    expectation = {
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
    name = "every hook a port offers changes the hook of libvirt";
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
    outcome = (received_value machine "firewall").bridges;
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
  {
    name = "libvirt defines the network default of libvirt where the port states none";
    outcome =
      let
        network_source =
          arguments:
          let
            path_match = file: file.path == "/var/lib/libvirt/qemu/networks/default.xml";
          in
          (head (filter path_match (root_work arguments).configuration_files)).source;
        stated_machine.hypervisor = machine.hypervisor // {
          networks.default = {
            bridge = "virbr0";
            gateway = {
              address = "192.168.122.1";
              prefix = 24;
            };
            leases = {
              first_address = "192.168.122.2";
              last_address = "192.168.122.254";
            };
          };
        };
      in
      network_source machine == network_source stated_machine;
    expectation = true;
  }
  {
    name = "a network that starts automatically is linked below autostart";
    outcome = map (link: link.path) (
      filter (link: match ".*/autostart/.*" link.path != null) machine_root_work.links
    );
    expectation = [ "/var/lib/libvirt/qemu/networks/autostart/default.xml" ];
  }
  {
    name = "a network that starts by hand has no link below autostart";
    outcome =
      let
        manual_machine.hypervisor = machine.hypervisor // {
          networks.guests = {
            bridge = "guests0";
            gateway = {
              address = "10.0.5.1";
              prefix = 24;
            };
            automation = false;
          };
        };
        manual_root_work = root_work manual_machine;
      in
      {
        links = map (link: link.path) (
          filter (link: match ".*/autostart/.*" link.path != null) manual_root_work.links
        );
        inherit (received_value manual_machine "firewall") bridges;
        files = map (file: file.path) manual_root_work.configuration_files;
      };
    expectation = {
      links = [ ];
      bridges = [ "guests0" ];
      files = [
        "/var/lib/libvirt/qemu.conf"
        "/var/lib/libvirt/qemu/networks/guests.xml"
        "/var/lib/libvirt/hooks/qemu"
      ];
    };
  }
  {
    name = "a gateway of a network changes its definition";
    outcome =
      let
        network_source =
          arguments:
          let
            path_match = file: file.path == "/var/lib/libvirt/qemu/networks/default.xml";
          in
          (head (filter path_match (root_work arguments).configuration_files)).source;
        moved_machine.hypervisor = machine.hypervisor // {
          networks.default = {
            bridge = "virbr0";
            gateway = {
              address = "192.168.150.1";
              prefix = 24;
            };
          };
        };
      in
      network_source machine == network_source moved_machine;
    expectation = false;
  }
  {
    name = "a network without its bridge misses a field";
    outcome = map (entry: entry.variant) (
      type.errors {
        type = node.port.settings;
        value.networks.default.gateway = {
          address = "10.0.0.1";
          prefix = 8;
        };
      }
    );
    expectation = [ "field_absence" ];
  }
]
