{ cymenixos, ... }:
let
  inherit (builtins) removeAttrs;
  inherit (cymenixos)
    dependency
    filling
    table
    type
    ;
  bootloader = import ../. { inherit cymenixos; };
  work = cymenixos.linux.structures.channels.bootloader;
  location_name = location: location.name;
  location_port = location: location.type.element.port or location.type.port;
  location_key = location: {
    inherit (location.type) variant;
    inherit (location_port location) key;
  };
  errors =
    type_value: value:
    map (entry: entry.variant) (
      type.errors {
        type = type_value;
        inherit value;
      }
    );
  menu = {
    path = "/boot/grub/grub.cfg";
    header = "set timeout=5\n";
    entry_template = "menuentry \"@title@\" { }\n";
  };
  files = {
    directory = "/boot/cymenixos";
    mount_point = "/";
  };
in
[
  {
    name = "a machine states its bootloader, and the machine marker binds it";
    outcome = {
      adapters = bootloader.adapters.name;
      markers = map (marker: marker.name) bootloader.markers;
    };
    expectation = {
      adapters = "required";
      markers = [ cymenixos.authority.machine_marker.name ];
    };
  }
  {
    name =
      "a bootloader port reads the flavors alone, and each bootloader the theme and the font it"
      + " draws its menu with";
    outcome = table location_name location_key (
      dependency.locations bootloader.dependencies
    );
    expectation = {
      flavors = {
        variant = "collection";
        key = "flavors.(flavor)";
      };
    };
  }
  {
    name = "a change of the adapter of the bootloader needs a migration";
    outcome = bootloader.adapter_cost.name;
    expectation = "migration";
  }
  {
    name = "a bootloader waits five seconds and retains three generations by default";
    outcome = filling {
      type = bootloader.settings;
      value = { };
    };
    expectation = {
      menu.timeout = 5;
      files.retention = 3;
    };
  }
  {
    name = "a bootloader with a timeout and a retention conforms";
    outcome = errors bootloader.settings {
      menu.timeout = 0;
      files.retention = 5;
    };
    expectation = [ ];
  }
  {
    name = "the settings of a bootloader know no directory, which only a system knows";
    outcome = errors bootloader.settings { files.directory = "/efi/cymenixos"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a bootloader port states no interface, since its menu and files are paths of a system";
    outcome = builtins.attrNames bootloader.interface.fields;
    expectation = [ ];
  }
  {
    name = "a timeout that is a text is a type mismatch";
    outcome = errors bootloader.settings { menu.timeout = "five"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting beside the menu and the files is unknown";
    outcome = errors bootloader.settings { splash = true; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the work of a bootloader of Linux conforms with its menu and files";
    outcome = errors work { inherit menu files; };
    expectation = [ ];
  }
  {
    name = "a work of a bootloader without its menu misses a field";
    outcome = errors work { inherit files; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a work whose menu lacks a header misses a field";
    outcome = errors work {
      menu = removeAttrs menu [ "header" ];
      inherit files;
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a bootloader installs no code on a disk unless it states its installation";
    outcome = filling {
      type = work;
      value = { inherit menu files; };
    };
    expectation = {
      menu = menu // {
        group_template = null;
        selection_template = null;
        firmware = null;
        environment = null;
      };
      files = files // {
        retention = null;
        growths = [ ];
      };
      installation = {
        disk = null;
        optical_disc = null;
        efi_system = null;
        boot_tree = null;
      };
      formats = [ ];
      pool_compatibilities = { };
      early_archive = null;
      firmware_selections = { };
      efi_signature = null;
      card_signature = false;
      payload = null;
      phases = {
        rescue = [ ];
        access = [ ];
        preparation = [ ];
        start = [ ];
        transition = [ ];
        home_activation = [ ];
        completion = [ ];
        release = [ ];
        provisioning = [ ];
        boot = [ ];
        signature = [ ];
      };
    };
  }
  {
    name =
      "a work with the program of its installation and the pool and partition it fills"
      + " conforms";
    outcome = errors work {
      inherit menu files;
      installation.disk = {
        tool = "/grub/bin/grub-bios-installation";
        pool = "system";
        partition = "bios_boot";
      };
    };
    expectation = [ ];
  }
  {
    name =
      "a work with the tree of its EFI system partition names its pool, its partition"
      + " and its mount point";
    outcome = errors work {
      inherit menu files;
      installation.efi_system = {
        tree = "/grub/efi_system";
        pool = "system";
        partition = "efi";
        mount_point = "/efi";
      };
    };
    expectation = [ ];
  }
  {
    name = "a program of the installation without the location it fills is a type mismatch";
    outcome = errors work {
      inherit menu files;
      installation.disk = "/grub/bin/grub-bios-installation";
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a work with the image of its optical disc conforms";
    outcome = errors work {
      inherit menu files;
      installation.optical_disc = "/grub/grub-optical-disc.img";
    };
    expectation = [ ];
  }
  {
    name = "an installation that is the text of one program is a type mismatch";
    outcome = errors work {
      inherit menu files;
      installation = "/grub/bin/grub-bios-installation";
    };
    expectation = [ "type_mismatch" ];
  }
]
