{ cymenixos, ... }:
let
  inherit (builtins) readFile;
  inherit (cymenixos)
    adapter
    contribution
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
    imap0
    mapAttrsToList
    optional
    optionals
    ;
  inherit (structure) field;
  inherit (cymenixos.contribution) values;
  type_mismatch = cymenixos.error.mismatch.type;
  state_directory = "/var/lib/libvirt";
  configuration_file = name: {
    path = "${state_directory}/${name}";
    source = "${./foreign_code}/${name}";
  };
  configuration_files = map configuration_file [
    "libvirtd.conf"
    "qemu.conf"
    "network.conf"
  ];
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
  backend_link = {
    path = "/var/lib/qemu/vhost-user";
    target = "/usr/share/qemu/vhost-user";
  };
  definitions_program = writeShellApplication {
    name = "libvirt-definitions";
    runtimeInputs = [ coreutils ];
    text = readFile ./definitions.sh;
  };
  definitions_step =
    libvirt:
    process.program_step "libvirt_definitions"
      "${definitions_program}/bin/libvirt-definitions"
      [ "${libvirt}" ]
      [ "activation" ];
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
    principal = permission.principal.service_identity emulator_account.name;
    resource = permission.resources.hardware_virtualization;
    actions = [ "use" ];
    mechanisms = [ "group" ];
  };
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
    }:
    {
      contributions = [
        (contribution ports.flavors.startup.init {
          services = map (daemon_service libvirt) [
            "libvirtd"
            "virtlogd"
          ];
        })
        (contribution ports.flavors.security.authorization {
          providers = [ libvirt ] ++ offers.authorization;
          needs = [ hardware_virtualization_need ];
        })
        (contribution ports.flavors.network.protection.firewall {
          bridges = [ "virbr0" ];
        })
        (contribution ports.flavors.base.hierarchy (
          offers.hierarchy
          // {
            groups = [ "kvm" ];
            service_accounts = [ emulator_account ];
            configuration_files = configuration_files ++ [ (hooks_file hooks) ];
            inherit directories;
            steps.transition = [ (definitions_step libvirt) ];
          }
        ))
      ];
    };
  account_outcome =
    { offers, hooks, ... }:
    {
      errors = optional (hooks != [ ]) hook_error;
      contributions = [
        (contribution ports.flavors.security.authorization {
          providers = offers.authorization;
        })
        (contribution ports.flavors.base.hierarchy offers.hierarchy)
      ];
    };
  outcomes = {
    machine = machine_outcome;
    account = account_outcome;
  };
in
adapter {
  port = ports.flavors.virtualization.hypervisor;
  name = "libvirt";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.security.authorization
    ports.flavors.network.protection.firewall
    ports.flavors.base.hierarchy
  ];
  settings = structure "libvirt" {
    package = field type.derivation { default = packages.libvirt; };
    emulator = field emulator_settings { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      contributions,
      ...
    }:
    let
      libvirt = settings.package;
      hooks = values [ "hooks" ] contributions;
      inherit (node) guests;
      presence = offer: guests.${offer} == "presence";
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
        hierarchy = {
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
    };
}
