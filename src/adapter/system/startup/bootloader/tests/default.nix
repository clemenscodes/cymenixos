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
  place_name = place: place.name;
  place_port = place: place.type.element.port or place.type.port;
  place_key = place: {
    inherit (place.type) variant;
    inherit (place_port place) key;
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
      presence = bootloader.presence.name;
      markers = map (marker: marker.name) bootloader.markers;
    };
    expectation = {
      presence = "requirement";
      markers = [ cymenixos.authority.machine_marker.name ];
    };
  }
  {
    name =
      "a bootloader reads the default flavor and the theme and the monospace font of every"
      + " flavor, so its menu looks as the default flavor";
    outcome = table place_name place_key (
      dependency.places bootloader.dependencies
    );
    expectation = {
      flavors = {
        variant = "collection";
        key = "flavors.(flavor)";
      };
      themes = {
        variant = "map";
        key = "flavors.(flavor).appearance.theme";
      };
      "fonts.monospace" = {
        variant = "map";
        key = "flavors.(flavor).appearance.fonts.monospace";
      };
    };
  }
  {
    name = "a change of the adapter of the bootloader needs a migration";
    outcome = bootloader.adapter_cost.name;
    expectation = "migration";
  }
  {
    name = "a bootloader waits five seconds and keeps its files in /boot and three generations";
    outcome = filling {
      type = bootloader.settings;
      value = { };
    };
    expectation = {
      menu.timeout = 5;
      files = {
        directory = "/boot/cymenixos";
        mount_point = "/";
        retention = 3;
      };
    };
  }
  {
    name = "a bootloader with a timeout and a directory conforms";
    outcome = errors bootloader.settings {
      menu.timeout = 0;
      files.directory = "/efi/cymenixos";
    };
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
    name = "the interface of a bootloader conforms with its menu and files";
    outcome = errors bootloader.interface { inherit menu files; };
    expectation = [ ];
  }
  {
    name = "an interface without its menu misses a field";
    outcome = errors bootloader.interface { inherit files; };
    expectation = [ "field_absence" ];
  }
  {
    name = "an interface whose menu lacks a header misses a field";
    outcome = errors bootloader.interface {
      menu = removeAttrs menu [ "header" ];
      inherit files;
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a bootloader installs no code on a disk unless it states its installation";
    outcome = filling {
      type = bootloader.interface;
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
      payload = null;
    };
  }
  {
    name =
      "an interface with the program of its installation and the pool and partition it fills"
      + " conforms";
    outcome = errors bootloader.interface {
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
      "an interface with the tree of its EFI system partition names its pool, its partition"
      + " and its mount point";
    outcome = errors bootloader.interface {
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
    name = "a program of the installation without the place it fills is a type mismatch";
    outcome = errors bootloader.interface {
      inherit menu files;
      installation.disk = "/grub/bin/grub-bios-installation";
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an interface with the image of its optical disc conforms";
    outcome = errors bootloader.interface {
      inherit menu files;
      installation.optical_disc = "/grub/grub-optical-disc.img";
    };
    expectation = [ ];
  }
  {
    name = "an installation that is the text of one program is a type mismatch";
    outcome = errors bootloader.interface {
      inherit menu files;
      installation = "/grub/bin/grub-bios-installation";
    };
    expectation = [ "type_mismatch" ];
  }
]
