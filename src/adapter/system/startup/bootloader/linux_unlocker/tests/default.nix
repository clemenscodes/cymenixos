{ cymenixos, ... }:
let
  inherit (builtins)
    elemAt
    filter
    genList
    match
    ;
  unlocker =
    cymenixos.tree.nodes."system/startup/bootloader".adapters.linux_unlocker;
  group_layer = {
    opening = "activation\n";
    closing = "deactivation\n";
    programs = [ ];
    kernel.options = [ "BLK_DEV_DM" ];
  };
  pool_layer = {
    opening = "import\n";
    closing = "export\n";
    programs = [ ];
    kernel = {
      options = [ "ZFS" ];
      integrations = [ "true\n" ];
      inputs = [ ];
    };
  };
  mount_layer = {
    opening = "mount\n";
    closing = "umount \"$1\"\n";
    programs = [ ];
    kernel = { };
  };
  boot_file_system = layers: {
    mount_point = "/boot";
    root = "";
    mount_stage = "start";
    firmware_drivers = null;
    boot_device = null;
    inherit layers;
    early_mount = mount_layer;
  };
  signed_port = {
    signing.file = "/nix/store/a-signing/bin/boot-signature";
    verification = {
      text = "verified() {\n  true\n}\n";
      programs = [ ];
    };
  };
  outcome =
    {
      start ? "kernel_payload",
      layers ? [ group_layer ],
      early_opening ? {
        text = "open_locations() {\n  true\n}\n";
        programs = [ ];
        kernel.options = [ "DM_CRYPT" ];
      },
      signature ? null,
      startup_signature ? null,
    }:
    let
      boot_work.file_systems = [ (boot_file_system layers) ];
      offer = {
        path = [ "provider" ];
        entry_names = { };
        value = boot_work;
      };
    in
    realization_view (
      unlocker.implementation {
        node = {
          menu.timeout = 5;
          files.retention = 3;
        };
        settings = {
          files = {
            directory = "/boot/cymenixos";
            mount_point = "/boot";
          };
          inherit signature;
          console = [ "ttyS0" ];
        };
        dependencies = {
          realizations.boot = [ offer ];
          firmware.start = start;
          unlocking.early_opening = early_opening;
          signature = startup_signature;
        };
      }
    );
  realization_view =
    result:
    result
    // {
      interface = builtins.head result.interface.realization.bootloader;
      emulation = builtins.head result.interface.realization.emulation;
    };
  variants =
    stated: map (stated_error: stated_error.variant) (stated.errors or [ ]);
  card_signature = {
    public_keys = [ "/keys/card.gpg" ];
    signer = null;
  };
  inherit (outcome { }) interface emulation;
  typed_line = input: "${input.prompt}${input.text}";
  mount_report = "rescue: /boot mounted";
  report_presence = line: match ".*${mount_report}.*" line != null;
  pool_interface =
    (outcome {
      layers = [
        group_layer
        pool_layer
      ];
    }).interface;
in
[
  {
    name =
      "the unlocker needs a firmware that starts a kernel, boot files whose layers an image"
      + " opens, an unlocking that opens its locations there, and a port that signs and verifies"
      + " a signature it states";
    outcome = map variants [
      (outcome { start = "menu_file"; })
      (outcome { layers = [ ]; })
      (outcome { early_opening = null; })
      (outcome { signature = card_signature; })
    ];
    expectation = [
      [ "type_mismatch" ]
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
    name =
      "a layer that adds code to the kernel, such as a pool of ZFS, changes the kernel and the"
      + " initramfs of the unlocker";
    outcome = {
      kernel = pool_interface.payload.kernel != interface.payload.kernel;
      initramfs = pool_interface.payload.initramfs != interface.payload.initramfs;
    };
    expectation = {
      kernel = true;
      initramfs = true;
    };
  }
  {
    name = "boot files are signed only where the unlocker states a signature";
    outcome =
      map
        (
          stated:
          map (
            invocation: baseNameOf invocation.program
          ) stated.interface.phases.signature
        )
        [
          (outcome { })
          (outcome {
            signature = card_signature;
            startup_signature = signed_port;
          })
        ];
    expectation = [
      [ ]
      [ "unlocker-signature" ]
    ];
  }
  {
    name =
      "the shell of rescue ends only once the console showed its report, and no typed line shows"
      + " that report by itself";
    outcome = {
      inherit (emulation.rescue) reports;
      last_input = elemAt emulation.rescue.inputs 2;
      echoes = filter report_presence (
        map typed_line (genList (elemAt emulation.rescue.inputs) 2)
      );
    };
    expectation = {
      reports = [ mount_report ];
      last_input = {
        prompt = mount_report;
        text = "exit";
      };
      echoes = [ ];
    };
  }
]
