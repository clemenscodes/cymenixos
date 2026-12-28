{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) field_values;
  inherit (builtins)
    concatMap
    concatStringsSep
    filter
    head
    ;
  inherit (cymenixos)
    adapter
    error
    linux
    packages
    process
    ports
    structure
    type
    ;
  inherit (packages.lib)
    concatMapStrings
    escapeShellArg
    optional
    optionals
    optionalString
    unique
    ;
  inherit (structure) field list_field;
  tools = packages.callPackage ./tools { inherit (linux) early_program; };
  menu_path = "/boot/unlocker/menu";
  environment_path = "/boot/unlocker/environment";
  signature_settings = structure "linux unlocker signature" {
    public_keys = list_field type.text;
    signer = field (type.option type.text) { default = null; };
  };
  start_error =
    start:
    error.mismatch.type {
      path = [ "adapter" ];
      expectation = "a firmware that starts the kernel_payload, as Libreboot with its unlocker";
      finding = "a firmware that starts the ${start}";
    };
  device_error =
    mount_point:
    error.mismatch.type {
      path = [
        "files"
        "mount_point"
      ];
      expectation =
        "boot files whose device and file system an image without the store opens, such as"
        + " a volume of a subpool";
      finding = "the file system at ${mount_point}, which states no such layers";
    };
  opening_error = error.mismatch.type {
    path = [ "unlocking" ];
    expectation = "an unlocking that opens its locations in an image without the store";
    finding = "an unlocking that states no early opening";
  };
  signing_error = error.mismatch.type {
    path = [ "signature" ];
    expectation =
      "a port system.startup.signature that signs the boot files and verifies them in an"
      + " image without the store";
    finding = "none that does both";
  };
  signature_program =
    {
      file_signing,
      signature,
      directories,
    }:
    let
      signer_text = optionalString (
        signature.signer != null
      ) "--signer ${escapeShellArg signature.signer} ";
      key_text = concatMapStrings (
        key: "--public-key ${escapeShellArg key} "
      ) signature.public_keys;
      directory_text = concatMapStrings (
        directory: " \"$root\"${escapeShellArg directory}"
      ) directories;
      program = packages.writeShellApplication {
        name = "unlocker-signature";
        text = ''
          root="$1"
          ${file_signing} ${signer_text}${key_text}--${directory_text}
        '';
      };
    in
    "${program}/bin/unlocker-signature";
in
adapter {
  port = ports.system.startup.bootloader;
  name = "linux_unlocker";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "bootloader"
    "emulation"
  ];
  dependencies = {
    realizations.boot = type.realizations "boot" channels.boot;
    firmware = type.adapter ports.system.hardware.firmware.platform;
    unlocking = type.adapter ports.system.storage.unlocking;
    signature = type.option (type.adapter ports.system.startup.signature);
  };
  settings = structure "linux_unlocker" {
    files = field cymenixos.linux.structures.boot.files { default = { }; };
    signature = field (type.option signature_settings) { default = null; };
    console = field (type.list type.text) { default = [ "tty0" ]; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      receptions = cymenixos.linux.offer_values dependencies.realizations.boot;
      files = settings.files // {
        inherit (node.files) retention;
      };
      inherit (dependencies.firmware) start;
      file_systems = field_values [ "file_systems" ] receptions;
      boot_presence = file_system: file_system.mount_point == files.mount_point;
      boot_file_systems = filter boot_presence file_systems;
      boot_file_system =
        if boot_file_systems == [ ] then
          {
            layers = [ ];
            early_mount = null;
          }
        else
          head boot_file_systems;
      device_layers = boot_file_system.layers or [ ];
      early_mount = boot_file_system.early_mount or null;
      early_opening = dependencies.unlocking.early_opening or null;
      startup_signature = dependencies.signature or null;
      signing =
        if startup_signature == null then { } else startup_signature.signing or { };
      file_signing = signing.file or null;
      verification =
        if startup_signature == null then
          null
        else
          startup_signature.verification or null;
      signature_presence = settings.signature != null;
      errors =
        optional (start != "kernel_payload") (start_error start)
        ++ optional (device_layers == [ ] || early_mount == null) (
          device_error files.mount_point
        )
        ++ optional (early_opening == null) opening_error
        ++ optional (
          signature_presence && (file_signing == null || verification == null)
        ) signing_error;
      layers = device_layers ++ [ early_mount ];
      parts = [ early_opening ] ++ layers;
      part_kernel = part: part.kernel or { };
      kernel_values = name: concatMap (part: (part_kernel part).${name} or [ ]) parts;
      kernel = packages.callPackage ./kernel {
        layer_options = unique (kernel_values "options");
        integrations = unique (kernel_values "integrations");
        inputs = unique (kernel_values "inputs");
      };
      verification_presence = signature_presence && verification != null;
      initramfs = packages.callPackage ./initramfs {
        inherit
          environment_path
          menu_path
          layers
          tools
          ;
        opening_text = early_opening.text;
        programs =
          concatMap (part: part.programs or [ ]) parts
          ++ optionals verification_presence verification.programs;
        verification_text = if verification_presence then verification.text else null;
        public_keys =
          if verification_presence then settings.signature.public_keys else [ ];
        timeout = node.menu.timeout;
      };
      signature_invocations = optional signature_presence (
        process.invocation (signature_program {
          inherit file_signing;
          inherit (settings) signature;
          directories = [
            files.directory
            (dirOf menu_path)
          ];
        }) [ "" ]
      );
      console_parameters = map (console: "console=${console}") settings.console;
      rescue_command =
        "grep -q ' ${files.mount_point} ' /proc/mounts"
        + " && printf 'rescue: %s %s\\n' ${files.mount_point} mounted";
      rescue_report = "rescue: ${files.mount_point} mounted";
    in
    if errors != [ ] then
      { inherit errors; }
    else
      {
        interface.realization.emulation = [
          {
            settings = {
              menu.timeout = 1;
              adapters.linux_unlocker = {
                console = [
                  "tty0"
                  "ttyS0,115200"
                ];
                signature = null;
              };
            };
            rescue = {
              inputs = [
                {
                  prompt = "Entry: ";
                  text = "s";
                }
                {
                  prompt = "rescue # ";
                  text = rescue_command;
                }
                {
                  prompt = rescue_report;
                  text = "exit";
                }
              ];
              reports = [ rescue_report ];
            };
          }
        ];
        interface.realization.bootloader = [
          {
            menu = {
              path = menu_path;
              header = "timeout\t${toString node.menu.timeout}\n";
              entry_template =
                "entry\t@identifier@\t@title@\t/boot@kernel@\t/boot@initramfs@"
                + "\t@parameters@\n";
              group_template = "@entries@";
              selection_template = "default\t@default@\n";
              environment = {
                path = environment_path;
                template = "next_entry=@entry@\n";
                size = 1024;
                filler = "#";
              };
              firmware = null;
            };
            files = files // {
              growths = field_values [ "growths" ] receptions;
            };
            installation = {
              disk = null;
              optical_disc = null;
            };
            formats = [
              "ext4"
              "zfs"
            ];
            phases.signature = signature_invocations;
            card_signature = file_signing != null;
            payload = {
              kernel = "${kernel}/kernel";
              initramfs = "${initramfs}/initrd";
              command_line = concatStringsSep " " console_parameters;
            };
          }
        ];
      };
}
