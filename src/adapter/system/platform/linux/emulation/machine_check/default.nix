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
}:
{
  configuration,
  scenario ? { },
}:
let
  inherit (builtins)
    attrNames
    concatMap
    concatStringsSep
    elem
    filter
    head
    isAttrs
    listToAttrs
    seq
    ;
  inherit (lib)
    nameValuePair
    optionalAttrs
    recursiveUpdate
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
  base_configuration = recursiveUpdate (replacement configuration) {
    system.startup.bootloader.menu.timeout = 0;
  };
  form = emulated_form base_configuration;
  probe_service = handoff: invocations: {
    adapter = "shell";
    output = "console";
    inherit invocations handoff;
    rescue = rest_invocation;
  };
  flavor_override =
    invocations: name:
    nameValuePair name {
      virtualization.hardware.adapter = [ "qemu" ];
      services.programs.machine_probe = probe_service power_off_invocation invocations;
    };
  test_configuration =
    { refusal, invocations }:
    recursiveUpdate (form.configuration { inherit refusal; }) {
      flavors = listToAttrs (map (flavor_override invocations) flavor_names);
    };
  assembled_machine =
    stated_configuration: machine_value (replacement stated_configuration);
  persisted_directories =
    configuration.system.storage.persistence.directories or [ ];
  tested_probes = probe_sequence {
    machine = assembled_machine (test_configuration {
      refusal = false;
      invocations = [ ];
    });
    flavor = flavor_name;
    scenario_probes = scenario.probes or [ ];
    inherit account secrets persisted_directories;
  };
  tested_machine =
    refusal:
    assembled_machine (test_configuration {
      inherit refusal;
      inherit (tested_probes) invocations;
    });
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
    (tested_machine false)
    .outcome.interfaces."system.hardware.firmware.platform".start;
  boot_source = boot_sources.${firmware_start};
  machine_boot = {
    attachment = "blank_disks";
    ending = "power_off";
    inherit boot_source;
    console_inputs = passphrase_inputs;
    boot_report = activation_report;
    probe_bound_seconds = 120;
    inherit (tested_probes) success_report;
    error_reports = console_error_reports ++ (scenario.error_reports or [ ]);
    prerequisite_reports = scenario.prerequisite_reports or [ ];
  };
  rescue_boot = machine_boot // {
    console_inputs = passphrase_inputs ++ form.rescue.inputs;
    prerequisite_reports = machine_boot.prerequisite_reports ++ form.rescue.reports;
  };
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
    (tested_machine false)
    .outcome.realizations."system.startup.bootloader".boot_partitions or { };
  boot_places = filter (place: place != null) [
    (boot_partitions.efi_system or null)
    (boot_partitions.bios_boot or null)
  ];
  boot_place_disks =
    place: configuration.system.storage.pools.${place.pool}.disks or [ ];
  boot_disk_names = concatMap boot_place_disks boot_places;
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
  blank_disk =
    name:
    let
      disk = configuration.system.hardware.disks.${name};
    in
    {
      role = "target_${name}";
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
      error_reports = [
        "error: cymenixos: "
        "error: check_children"
        "error: authentication error"
        "error: access denied"
        "error: invalid passphrase"
      ];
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
in
{
  machine = installation_gate {
    name = "machine";
    stated_machine = tested_machine false;
    subsequent_boots = [
      machine_boot
      second_boot
    ];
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
    stated_machine = tested_machine true;
    subsequent_boots = [ refusal_boot ];
  };
}
