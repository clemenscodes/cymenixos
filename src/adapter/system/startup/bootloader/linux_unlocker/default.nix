{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    error
    linux
    packages
    ports
    structure
    type
    ;
  inherit (packages.lib) hasPrefix optional removePrefix;
  inherit (structure) field list_field;
  menu = linux.grub_menu { inherit cymenixos; };
  signature = import ../../../../platform/linux/grub_menu/signature {
    inherit packages;
    inherit (cymenixos) process;
  };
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
      expectation = "boot files on a volume of LVM, which the unlocker activates";
      finding = "the file system at ${mount_point} on another device";
    };
  enrollment_error = error.mismatch.type {
    path = [ "unlocking" ];
    expectation = "an unlocking whose policy is a passphrase together with cards";
    finding = "an unlocking that enrolls no card";
  };
  keyring =
    public_keys:
    packages.runCommand "unlocker-keyring"
      { nativeBuildInputs = [ packages.gnupg ]; }
      ''
        export GNUPGHOME="$PWD/home"
        mkdir --mode 0700 "$GNUPGHOME"
        for key in ${packages.lib.escapeShellArgs public_keys}; do
          gpg --batch --quiet --import "$key"
        done
        gpg --batch --export > "$out"
      '';
in
adapter {
  port = ports.system.startup.bootloader;
  name = "linux_unlocker";
  receivers = [ ports.flavors.base.hierarchy ];
  dependencies = {
    firmware = type.adapter ports.system.hardware.firmware.platform;
    unlocking = type.adapter ports.system.storage.unlocking;
  };
  settings = structure "linux_unlocker" {
    signature = field (type.option signature_settings) { default = null; };
    console = field (type.list type.text) { default = [ "tty0" ]; };
  };
  implementation =
    {
      node,
      settings,
      contributions,
      dependencies,
      ...
    }:
    let
      inherit (node) files;
      inherit (dependencies.firmware) start;
      boot_reading = menu.file_reading {
        file_systems = contribution.values [ "file_systems" ] contributions;
        inherit (files) mount_point;
      };
      boot_device =
        if
          boot_reading.boot_device != null && hasPrefix "lvm/" boot_reading.boot_device
        then
          "/dev/mapper/${removePrefix "lvm/" boot_reading.boot_device}"
        else
          null;
      enrollment = (dependencies.unlocking.installation or { }).enrollment or null;
      errors =
        optional (start != "kernel_payload") (start_error start)
        ++ optional (boot_device == null) (device_error files.mount_point)
        ++ optional (enrollment == null) enrollment_error;
      kernel = packages.callPackage ./kernel { };
      initramfs = packages.callPackage ./initramfs {
        inherit
          boot_device
          environment_path
          menu_path
          ;
        inherit (linux) card_key;
        inherit (enrollment) cards;
        firmware_image = enrollment.firmware_source;
        keyring =
          if settings.signature == null then
            null
          else
            keyring settings.signature.public_keys;
        timeout = node.menu.timeout;
      };
      signature_part = signature {
        settings = settings.signature;
        boot_directory = files.directory;
        menu_directory = dirOf menu_path;
      };
      console_parameters = map (console: "console=${console}") settings.console;
    in
    if errors != [ ] then
      { inherit errors; }
    else
      {
        interface = {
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
            growths = contribution.values [ "growths" ] contributions;
          };
          installation = {
            disk = null;
            optical_disc = null;
          };
          formats = [ "ext4" ];
          payload = {
            kernel = "${kernel}/kernel";
            initramfs = "${initramfs}/initrd";
            command_line = builtins.concatStringsSep " " console_parameters;
          };
        };
        contributions = [
          (contribution ports.flavors.base.hierarchy {
            steps.signature = signature_part.steps;
          })
        ];
      };
}
