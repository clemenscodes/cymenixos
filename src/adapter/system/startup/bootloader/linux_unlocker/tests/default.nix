{ cymenixos, ... }:
let
  inherit (builtins) match;
  unlocker =
    cymenixos.tree.nodes."system/startup/bootloader".adapters.linux_unlocker;
  boot_file_system = boot_device: {
    mount_point = "/boot";
    root = "";
    mount_plan = "start";
    firmware_drivers = null;
    inherit boot_device;
  };
  outcome =
    {
      start ? "kernel_payload",
      boot_device ? "lvm/system-boot",
      enrollment ? {
        cards = [
          {
            relying_party = "nani";
            salt = "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=";
          }
        ];
        firmware_source = "/dev/mtd0";
      },
      signature ? null,
    }:
    unlocker.implementation {
      node = {
        menu.timeout = 5;
        files = {
          directory = "/boot/cymenixos";
          mount_point = "/boot";
          retention = 3;
        };
      };
      settings = {
        inherit signature;
        console = [ "ttyS0" ];
      };
      contributions = [ { file_systems = [ (boot_file_system boot_device) ]; } ];
      dependencies = {
        firmware.start = start;
        unlocking.installation.enrollment = enrollment;
      };
    };
  variants =
    stated: map (stated_error: stated_error.variant) (stated.errors or [ ]);
  inherit (outcome { }) interface;
in
[
  {
    name =
      "the unlocker needs a firmware that starts a kernel, boot files on a volume of LVM and an"
      + " unlocking with cards";
    outcome = map variants [
      (outcome { start = "grub_configuration"; })
      (outcome { boot_device = null; })
      (outcome { enrollment = null; })
    ];
    expectation = [
      [ "type_mismatch" ]
      [ "type_mismatch" ]
      [ "type_mismatch" ]
    ];
  }
  {
    name = "the menu has a line per entry and an environment that names the next entry";
    outcome = {
      inherit (interface.menu) path entry_template group_template;
      environment = interface.menu.environment.path;
      template = interface.menu.environment.template;
    };
    expectation = {
      path = "/boot/unlocker/menu";
      entry_template =
        "entry\t@identifier@\t@title@\t/boot@kernel@\t/boot@initramfs@"
        + "\t@parameters@\n";
      group_template = "@entries@";
      environment = "/boot/unlocker/environment";
      template = "next_entry=@entry@\n";
    };
  }
  {
    name = "the payload is the kernel and the initramfs of the unlocker with its consoles";
    outcome = {
      kernel = match ".*-unlocker-kernel-.*/kernel" interface.payload.kernel != null;
      initramfs =
        match ".*-unlocker-initramfs/initrd" interface.payload.initramfs != null;
      inherit (interface.payload) command_line;
    };
    expectation = {
      kernel = true;
      initramfs = true;
      command_line = "console=ttyS0";
    };
  }
  {
    name = "boot files are signed only where the unlocker states a signature";
    outcome =
      map
        (
          stated:
          map (step: step.name) (builtins.head stated.contributions).value.steps.signature
        )
        [
          (outcome { })
          (outcome {
            signature = {
              public_keys = [ "/keys/card.gpg" ];
              signer = null;
            };
          })
        ];
    expectation = [
      [ ]
      [ "boot_signature" ]
    ];
  }
]
