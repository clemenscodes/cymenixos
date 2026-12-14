{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) field_values;
  inherit (builtins)
    attrValues
    hashString
    mapAttrs
    readFile
    substring
    ;
  inherit (cymenixos)
    adapter
    packages
    permission
    ports
    process
    structure
    type
    ;
  inherit (cymenixos.packages)
    callPackage
    coreutils
    lib
    linkFarm
    spice-glib
    swtpm
    virtiofsd
    writeShellApplication
    writeText
    xmlstarlet
    ;
  inherit (lib)
    concatLines
    concatLists
    concatStringsSep
    filterAttrs
    imap0
    mapAttrsToList
    optional
    optionals
    ;
  inherit (structure) field;
  type_mismatch = cymenixos.error.mismatch.type;
  state_directory = "/var/lib/libvirt";
  emulator_configuration = {
    path = "${state_directory}/qemu.conf";
    source = "${./foreign_code/qemu.conf}";
  };
  directories = [
    { path = state_directory; }
    {
      path = "/var/log/libvirt";
      mode = "0700";
    }
    {
      path = "/var/cache/libvirt";
      mode = "0711";
    }
  ];
  default_networks.default = {
    bridge = "virbr0";
    automation = true;
    gateway = {
      address = "192.168.122.1";
      prefix = 24;
    };
    leases = {
      first_address = "192.168.122.2";
      last_address = "192.168.122.254";
    };
  };
  network_directory = "${state_directory}/qemu/networks";
  digest = name: hashString "sha256" "libvirt-network-${name}";
  digest_part =
    name: start: length:
    substring start length (digest name);
  network_identity =
    name:
    concatStringsSep "-" [
      (digest_part name 0 8)
      (digest_part name 8 4)
      (digest_part name 12 4)
      (digest_part name 16 4)
      (digest_part name 20 12)
    ];
  hardware_address =
    name:
    concatStringsSep ":" [
      "52:54:00"
      (digest_part name 0 2)
      (digest_part name 2 2)
      (digest_part name 4 2)
    ];
  lease_lines =
    leases:
    optionals (leases != null) [
      "    <dhcp>"
      "      <range start='${leases.first_address}' end='${leases.last_address}'/>"
      "    </dhcp>"
    ];
  network_text =
    name: network:
    let
      inherit (network) gateway;
      prefix = toString gateway.prefix;
      address_line = "  <ip address='${gateway.address}' prefix='${prefix}'>";
    in
    concatLines (
      [
        "<network>"
        "  <name>${name}</name>"
        "  <uuid>${network_identity name}</uuid>"
        "  <forward/>"
        "  <bridge name='${network.bridge}'/>"
        "  <mac address='${hardware_address name}'/>"
        address_line
      ]
      ++ lease_lines network.leases
      ++ [
        "  </ip>"
        "</network>"
      ]
    );
  network_file =
    name: network:
    let
      text = network_text name network;
      file = writeText "libvirt-network-${name}.xml" text;
    in
    {
      path = "${network_directory}/${name}.xml";
      source = "${file}";
    };
  network_link = name: _: {
    path = "${network_directory}/autostart/${name}.xml";
    target = "${network_directory}/${name}.xml";
  };
  automatic_start = _: network: network.automation;
  network_files = networks: attrValues (mapAttrs network_file networks);
  network_links =
    networks:
    attrValues (mapAttrs network_link (filterAttrs automatic_start networks));
  network_bridge = network: network.bridge;
  backend_link = {
    path = "/var/lib/qemu/vhost-user";
    target = "/usr/share/qemu/vhost-user";
  };
  definitions_program = writeShellApplication {
    name = "libvirt-definitions";
    runtimeInputs = [ coreutils ];
    text = readFile ./definitions.sh;
  };
  definitions_invocation =
    libvirt:
    process.invocation "${definitions_program}/bin/libvirt-definitions" [
      "${libvirt}"
    ];
  environment_line = name: value: "${name}=${value}";
  argument_text = argument: argument.text;
  moment_entries =
    directory: hook: moment:
    let
      moment_invocation = hook.${moment};
      moment_directory = "${directory}/${moment}";
      argument_texts = map argument_text moment_invocation.arguments;
      inherit (moment_invocation) environment;
      environment_lines = mapAttrsToList environment_line environment;
      hook_entry = name: text: {
        name = "${moment_directory}/${name}";
        path = writeText "guest-hook-${name}" text;
      };
    in
    optionals (moment_invocation != null) [
      (hook_entry "program" moment_invocation.program)
      (hook_entry "arguments" (concatLines argument_texts))
      (hook_entry "environment" (concatLines environment_lines))
    ];
  hook_entries =
    index: hook:
    let
      directory = toString index;
      devices_entry = {
        name = "${directory}/devices";
        path = writeText "guest-hook-devices" (concatLines hook.devices);
      };
    in
    [ devices_entry ]
    ++ moment_entries directory hook "start"
    ++ moment_entries directory hook "stop";
  hook_tree =
    hooks:
    let
      entries = concatLists (imap0 hook_entries hooks);
    in
    linkFarm "libvirt-guest-hooks" entries;
  hooks_program =
    hooks:
    writeShellApplication {
      name = "libvirt-guest-hooks";
      runtimeInputs = [
        coreutils
        xmlstarlet
      ];
      runtimeEnv.hook_tree = "${hook_tree hooks}";
      text = readFile ./guest_hooks.sh;
    };
  hooks_file = hooks: {
    path = "${state_directory}/hooks/qemu";
    source = "${hooks_program hooks}/bin/libvirt-guest-hooks";
    mode = "0755";
  };
  hook_error = type_mismatch {
    path = [ "authority" ];
    expectation = "the authority of the machine, whose hypervisor runs hooks";
    finding = "the authority of the account and hooks of other ports";
  };
  emulator_account = {
    name = "qemu-libvirtd";
    groups = [ "kvm" ];
  };
  hardware_virtualization_need = permission.need {
    principal = permission.principal.service_account emulator_account.name;
    resource = permission.resources.hardware_virtualization;
    actions = [ "use" ];
    mechanisms = [ "group" ];
  };
  hypervisor_realization = action_name: identity: {
    resource_name = "hypervisor";
    actions = [ action_name ];
    action_identities = [ "org.libvirt.unix.${identity}" ];
  };
  hypervisor_realizations = [
    (hypervisor_realization "use" "monitor")
    (hypervisor_realization "administer" "manage")
  ];
  daemon_service = libvirt: name: {
    inherit name;
    log = { inherit name; };
    invocation = process.invocation "${libvirt}/sbin/${name}" [ ] // {
      environment.PATH = "/usr/bin";
    };
  };
  redirection_helper = {
    path = "/usr/bin/spice-client-glib-usb-acl-helper";
    source = "${spice-glib}/bin/spice-client-glib-usb-acl-helper";
    mode = "0755";
    capabilities = "cap_fowner+ep";
  };
  emulator_settings = structure "libvirt emulator" {
    package = field type.derivation { default = packages.qemu; };
  };
  machine_outcome =
    {
      libvirt,
      offers,
      hooks,
      networks,
    }:
    {
      interface.realization = {
        services = [
          {
            services = map (daemon_service libvirt) [
              "libvirtd"
              "virtlogd"
            ];
          }
        ];
        authorization = [
          {
            providers = [ libvirt ] ++ offers.authorization;
            needs = [ hardware_virtualization_need ];
            realizations = hypervisor_realizations;
          }
        ];
        firewall = [
          {
            bridges = map network_bridge (attrValues networks);
          }
        ];
        root = [
          (
            offers.root_work
            // {
              groups = [ "kvm" ];
              service_accounts = [ emulator_account ];
              configuration_files = [
                emulator_configuration
              ]
              ++ network_files networks
              ++ [ (hooks_file hooks) ];
              links = offers.root_work.links ++ network_links networks;
              inherit directories;
              phases.transition = [ (definitions_invocation libvirt) ];
            }
          )
        ];
      };
    };
  account_outcome =
    { offers, hooks, ... }:
    {
      errors = optional (hooks != [ ]) hook_error;
      interface.realization = {
        authorization = [
          {
            providers = offers.authorization;
            realizations = hypervisor_realizations;
          }
        ];
        root = [ offers.root_work ];
      };
    };
  outcomes = {
    machine = machine_outcome;
    account = account_outcome;
  };
in
adapter {
  port = ports.flavors.virtualization.hypervisor;
  name = "libvirt";
  kernel_interfaces = [ "linux" ];
  dependencies = {
    processor = type.adapter ports.system.hardware.processor;
    realizations.hypervisor = type.realizations "hypervisor" channels.hypervisor;
  };
  realizations = [
    "services"
    "authorization"
    "firewall"
    "root"
  ];
  required_realizations = [
    "authorization"
    "root"
  ];
  settings = structure "libvirt" {
    package = field type.derivation { default = packages.libvirt; };
    emulator = field emulator_settings { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      libvirt = settings.package;
      receptions = cymenixos.linux.offer_values dependencies.realizations.hypervisor;
      hooks = field_values [ "hooks" ] receptions;
      inherit (node) guests;
      presence = offer: guests.${offer};
      module_presence = presence "trusted_platform_module";
      sharing_presence = presence "directory_sharing";
      redirection_presence = presence "device_redirection";
      privileged_programs = optional redirection_presence redirection_helper;
      firmware_descriptors = callPackage ./firmware_descriptors {
        emulator = settings.emulator.package;
      };
      firmware_link = {
        path = "/var/lib/qemu/firmware";
        target = "${firmware_descriptors}";
      };
      offers = {
        authorization = optional redirection_presence spice-glib;
        root_work = {
          programs = [
            libvirt
            settings.emulator.package
          ]
          ++ optional module_presence swtpm
          ++ optional sharing_presence virtiofsd;
          inherit privileged_programs;
          links = [
            firmware_link
            backend_link
          ];
        };
      };
    in
    outcomes.${node.authority} {
      inherit libvirt offers hooks;
      networks = if node.networks == { } then default_networks else node.networks;
    };
}
