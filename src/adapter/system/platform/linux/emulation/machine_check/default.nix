{
  lib,
  machine_value,
  emulation,
  emulated_form,
  probe_sequence,
  secret_replacement,
  installation_flavor,
  card_emulator,
  console_error_reports,
  flash_image,
  test_card,
  boot_signing,
  deploy_rehearsal,
}:
{
  configuration,
  scenario ? { },
}:
let
  inherit (builtins)
    attrNames
    attrValues
    concatMap
    concatStringsSep
    elem
    filter
    head
    isAttrs
    listToAttrs
    mapAttrs
    seq
    ;
  inherit (lib)
    nameValuePair
    optionalAttrs
    recursiveUpdate
    unique
    ;
  inherit (emulation)
    power_off_invocation
    rest_invocation
    ;
  flavor_name = configuration.flavors.default_flavor;
  flavor = configuration.flavors.${flavor_name};
  report_tag = flavor.identity.host_name.name;
  automatic_account =
    stated_flavor: stated_flavor.display.manager.automatic_login.account or null;
  account = automatic_account flavor;
  passphrase = "test-passphrase";
  activation_report = "cymenixos: activated ";
  flash_presence = configuration.system.hardware.firmware ? flash;
  flavor_names = filter (
    name: name != "default_flavor" && isAttrs configuration.flavors.${name}
  ) (attrNames configuration.flavors);
  inherit (secret_replacement { inherit configuration; }) secrets replacement;
  prepared_configuration =
    stated_configuration:
    recursiveUpdate (replacement stated_configuration) {
      system.startup.bootloader.menu.timeout = 0;
    };
  base_configuration = prepared_configuration configuration;
  form = emulated_form base_configuration;
  probe_service = handoff: invocations: {
    adapter = "shell";
    output = "console";
    inherit invocations handoff;
    rescue = rest_invocation;
  };
  flavor_override =
    handoff: invocations: name:
    nameValuePair name {
      virtualization.hardware.adapter = [ "qemu" ];
      services.programs.machine_probe = probe_service handoff invocations;
      startup.init.services.readiness.retry = {
        interval.milliseconds = 100;
        time_bound.milliseconds = 300000;
      };
    };
  form_configuration =
    stated_form:
    {
      refusal,
      invocations,
      handoff,
    }:
    recursiveUpdate (stated_form.configuration { inherit refusal; }) {
      flavors = listToAttrs (map (flavor_override handoff invocations) flavor_names);
    };
  test_configuration = form_configuration form;
  assembled_machine =
    stated_configuration: machine_value (replacement stated_configuration);
  scenario_services = scenario.services or [ ];
  service_report = stated: "probe: ${stated.expectation}";
  service_reports = concatMap (
    service: map service_report service.records
  ) scenario_services;
  completion_probe = service: {
    inherit (service) name;
    expectation = "every probe of the ${service.name} finished";
    repetition = true;
    readiness = false;
    retry_bound = 900000;
    invocation = emulation.probe_completion service.ledger;
  };
  completion_probes = map completion_probe scenario_services;
  persisted_directories =
    configuration.system.storage.persistence.directories or [ ];
  tested_probes = probe_sequence {
    machine = assembled_machine (test_configuration {
      refusal = false;
      invocations = [ ];
      handoff = power_off_invocation;
    });
    flavor = flavor_name;
    scenario_probes = completion_probes ++ scenario.probes or [ ];
    inherit account secrets persisted_directories;
  };
  tested_machine = assembled_machine (test_configuration {
    refusal = false;
    inherit (tested_probes) invocations;
    handoff = power_off_invocation;
  });
  start_flavor =
    name: stated_flavor:
    if name == "default_flavor" then
      stated_flavor
    else
      removeAttrs stated_flavor [
        "appearance"
        "applications"
        "audio"
        "display"
      ];
  refusal_configuration = test_configuration {
    refusal = true;
    invocations = [ ];
    handoff = power_off_invocation;
  };
  refusal_machine = assembled_machine (
    removeAttrs refusal_configuration [ "preferences" ]
    // {
      flavors = mapAttrs start_flavor refusal_configuration.flavors;
    }
  );
  installer =
    stated_machine:
    machine_value {
      inherit (emulation) system;
      flavors = {
        default_flavor = "console";
        console = installation_flavor {
          machine = stated_machine;
          inherit passphrase;
          inherit (form) firmware_image;
        };
      };
    };
  passphrase_input = {
    prompt = concatStringsSep "\n" form.passphrase_prompts;
    text = passphrase;
    concealment = true;
  };
  passphrase_inputs =
    if form.passphrase_prompts == [ ] then [ ] else [ passphrase_input ];
  boot_sources = {
    efi_application = "uefi";
    boot_sector = "disk";
    menu_file = "payload";
    kernel_payload = "firmware";
  };
  firmware_start =
    tested_machine.outcome.interfaces."system.hardware.firmware.platform".start;
  boot_source = boot_sources.${firmware_start};
  machine_boot = {
    attachment = "blank_disks";
    ending = "power_off";
    inherit boot_source;
    console_inputs = passphrase_inputs;
    boot_report = activation_report;
    probe_bound_seconds = 1800;
    inherit (tested_probes) success_report;
    error_reports = console_error_reports ++ (scenario.error_reports or [ ]);
    prerequisite_reports = service_reports;
  };
  rescue_boot = machine_boot // {
    console_inputs = passphrase_inputs ++ form.rescue.inputs;
    prerequisite_reports = machine_boot.prerequisite_reports ++ form.rescue.reports;
  };
  absence_boot =
    {
      absent_disks,
      reports,
      error_exemptions,
      success_report,
      wait_seconds,
      boot_report ? activation_report,
      console_inputs ? passphrase_inputs,
    }:
    {
      absent_blank_disks = map disk_role absent_disks;
      inherit
        boot_report
        boot_source
        console_inputs
        error_exemptions
        success_report
        wait_seconds
        ;
      probe_bound_seconds = 1800;
      error_reports = console_error_reports ++ (scenario.error_reports or [ ]);
      prerequisite_reports = reports;
    };
  recovered_boots = absence: [
    (absence_boot absence)
    machine_boot
  ];
  absence_boots = concatMap recovered_boots (scenario.absences or [ ]);
  second_boot = if form.rescue == null then machine_boot else rescue_boot;
  refusal_report = concatStringsSep "\n" form.refusal_reports;
  refusal_boot = {
    attachment = "blank_disks";
    inherit boot_source;
    console_inputs = passphrase_inputs;
    boot_report = refusal_report;
    success_report = refusal_report;
  };
  console_logs = ''
    for console_log in serial-*.log serial.log; do
      if [ -e "$console_log" ]; then
        echo "${report_tag}: $console_log:"
        tr --delete '\r\000' < "$console_log" | sed 's/\x1b\[[0-9;?]*[A-Za-z]//g'
      fi
    done
  '';
  boot_partitions =
    tested_machine.outcome.realizations."system.startup.bootloader".boot_partitions
      or { };
  boot_locations = filter (location: location != null) [
    (boot_partitions.efi_system or null)
    (boot_partitions.bios_boot or null)
  ];
  boot_location_disks =
    location: configuration.system.storage.pools.${location.pool}.disks or [ ];
  boot_disk_names = concatMap boot_location_disks boot_locations;
  remaining_disk_presence = name: !(elem name boot_disk_names);
  disk_names =
    boot_disk_names
    ++ filter remaining_disk_presence (
      attrNames configuration.system.hardware.disks
    );
  bus_drivers = {
    sata = "ahci";
    nvme = "nvme";
    virtio = "virtio_blk";
    usb = "usb_storage";
  };
  driver_refusal =
    disk_name: driver:
    throw (
      "error: machine_check: ${report_tag}: the initramfs of ${flavor_name} contains no"
      + " ${driver}, the driver of the bus of the disk ${disk_name}"
    );
  disk_driver =
    name: bus_drivers.${configuration.system.hardware.disks.${name}.bus or "sata"};
  driven_machine =
    stated_machine:
    let
      initramfs =
        stated_machine.outcome.interfaces."flavors.${flavor_name}.startup.initramfs";
      undriven_presence = name: !(elem (disk_driver name) (initramfs.modules or [ ]));
      undriven_names = filter undriven_presence (
        attrNames configuration.system.hardware.disks
      );
      undriven_name = head undriven_names;
    in
    if undriven_names == [ ] then
      stated_machine
    else
      driver_refusal undriven_name (disk_driver undriven_name);
  bus_controllers = {
    sata = "ahci";
    nvme = "nvme";
    virtio = "virtio";
    usb = "usb";
  };
  disk_role = name: "target_${name}";
  blank_disk =
    name:
    let
      disk = configuration.system.hardware.disks.${name};
    in
    {
      role = disk_role name;
      inherit (disk) serial;
      controller = bus_controllers.${disk.bus or "sata"};
      size = "96G";
    };
  storage_refusal = throw (
    "error: machine_check: ${report_tag}: the disks of system.storage yield no storage"
    + " declaration, which an installation writes; state an adapter of the disks that declares"
    + " them, such as device"
  );
  installed_machine =
    stated_machine:
    let
      disks = stated_machine.outcome.interfaces."system.storage.disks" or { };
    in
    if (disks.storage or null) == null then storage_refusal else stated_machine;
  installation_roots = stated_machine: [
    stated_machine.generation
    stated_machine.generation.closure
  ];
  installation_error_reports = [
    "error: cymenixos: "
    "error: check_children"
    "error: authentication error"
    "error: access denied"
    "error: invalid passphrase"
  ];
  installation_gate =
    {
      name,
      stated_machine,
      subsequent_boots,
    }:
    seq (driven_machine (installed_machine stated_machine)) emulation.gate {
      inherit name subsequent_boots;
      report_tag = scenario.report_tag or report_tag;
      machine = installer stated_machine;
      closure_roots = installation_roots stated_machine;
      firmware_image = if flash_presence then flash_image stated_machine else null;
      boot_source = "kernel";
      memory = "4096";
      disk_bus = "virtio";
      emulator = card_emulator;
      display_arguments = concatStringsSep " " [
        "-nodefaults -vga none -device VGA,addr=0x2"
        "-netdev user,id=network -device e1000,netdev=network,addr=0x3"
        "-device qemu-xhci,id=card_bus"
        "-device canokey,bus=card_bus.0,file=card.state"
      ];
      blank_disks = map blank_disk disk_names;
      boot_report = "probe: installer ready";
      success_report = "probe: installed";
      probe_bound_seconds = 3600;
      error_reports = installation_error_reports;
      error_commands = console_logs + (scenario.error_commands or "");
      success_commands = console_logs;
    }
    // {
      inherit (stated_machine) generation;
    };
  window_flavor = name: {
    inherit name;
    value.virtualization.hardware = {
      adapter = [ "qemu" ];
      adapters.qemu.consoles = [
        "ttyS0,115200"
        "tty0"
      ];
    };
  };
  window_configuration =
    let
      stated = recursiveUpdate (form.configuration { refusal = false; }) {
        system.hardware.firmware.flash.signature = {
          public_keys = [ "${test_card}/card_public.gpg" ];
          signer = null;
        };
        flavors = listToAttrs (map window_flavor flavor_names);
      };
    in
    stated
    // {
      system = stated.system // {
        storage = removeAttrs emulation.system.storage [ "shares" ];
        inherit (emulation.system) startup;
        hardware = stated.system.hardware // {
          firmware = stated.system.hardware.firmware // {
            inherit (emulation.system.hardware.firmware) platform;
          };
        };
      };
    };
  window_machine = assembled_machine window_configuration;
  rehearsal_scenario = scenario.deploy_rehearsal or { };
  rehearsal_endpoint = configuration.system.storage.unlocking.endpoint or { };
  rehearsal_account = rehearsal_endpoint.account or "root";
  shell_presence =
    name:
    (configuration.flavors.${name}.network.remote.shell.adapter or null) != null;
  access_keys =
    name:
    let
      shell = configuration.flavors.${name}.network.remote.shell;
    in
    unique (
      (shell.authorized_keys.${rehearsal_account} or [ ])
      ++ [ deploy_rehearsal.access_public_key ]
    );
  access_override =
    name:
    nameValuePair name {
      network.remote.shell.authorized_keys.${rehearsal_account} = access_keys name;
    };
  access_configuration =
    stated_configuration:
    recursiveUpdate stated_configuration {
      flavors = listToAttrs (
        map access_override (filter shell_presence flavor_names)
      );
    };
  rehearsal_form =
    stated_configuration:
    emulated_form (
      access_configuration (prepared_configuration stated_configuration)
    );
  rehearsal_source = rehearsal_scenario.old_configuration or configuration;
  new_rehearsal = assembled_machine (
    form_configuration (rehearsal_form configuration) {
      refusal = false;
      inherit (tested_probes) invocations;
      handoff = power_off_invocation;
    }
  );
  old_rehearsal = assembled_machine (
    form_configuration (rehearsal_form rehearsal_source) {
      refusal = false;
      invocations = [ ];
      handoff = rest_invocation;
    }
  );
  discovery_domain =
    (flavor.network.names.discovery.domains or { }).name or "local";
  network_interfaces = attrValues (
    configuration.system.hardware.network_interfaces or { }
  );
  hardware_address =
    if network_interfaces == [ ] then
      "52:54:00:00:00:01"
    else
      (head network_interfaces).hardware_address;
  firmware_refusal_text = throw (
    "error: machine_check: ${report_tag}: the deployment rehearsal starts a machine"
    + " through UEFI alone, and the firmware of this machine starts ${firmware_start}"
  );
  rehearsed_machine =
    if firmware_start == "efi_application" then
      driven_machine (installed_machine new_rehearsal)
    else
      firmware_refusal_text;
  rehearsal = seq rehearsed_machine deploy_rehearsal.gate {
    name = "deploy_rehearsal";
    report_tag = scenario.report_tag or report_tag;
    installer = installer old_rehearsal;
    installer_roots = installation_roots old_rehearsal;
    target = new_rehearsal;
    blank_disks = map blank_disk disk_names;
    inherit passphrase hardware_address;
    inherit (form) passphrase_prompts;
    host_name = "${report_tag}.${discovery_domain}";
    flake_attribute = report_tag;
    account = rehearsal_account;
    memory = rehearsal_scenario.memory or "4096";
    inherit (tested_probes) success_report;
    prerequisite_reports = service_reports;
    target_error_reports = console_error_reports ++ (scenario.error_reports or [ ]);
    installer_error_reports = installation_error_reports ++ [ "error: probe:" ];
    deployer_error_reports = console_error_reports;
  };
in
{
  deploy_rehearsal = rehearsal;
  machine = installation_gate {
    name = "machine";
    stated_machine = tested_machine;
    subsequent_boots = [
      machine_boot
      second_boot
    ]
    ++ absence_boots;
  };
}
// optionalAttrs flash_presence {
  window = emulation.window {
    name = "${report_tag}-machine";
    machine = window_machine;
    firmware_image = flash_image window_machine;
    inherit boot_signing;
    remote_shell = {
      inherit account;
      port = 10022;
      authorized_keys_file = "/home/${account}/.ssh/authorized_keys";
    };
  };
}
// optionalAttrs form.refusal_presence {
  firmware_refusal = installation_gate {
    name = "firmware_refusal";
    stated_machine = refusal_machine;
    subsequent_boots = [ refusal_boot ];
  };
}
