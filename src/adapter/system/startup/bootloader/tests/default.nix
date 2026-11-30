{ core }:
let
  inherit (builtins) removeAttrs;
  inherit (core.module_system) filling type;
  bootloader = import ../. { inherit core; };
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
      markers = [ core.authority.machine_marker.name ];
    };
  }
  {
    name = "a change of the adapter of the bootloader needs a migration";
    outcome = bootloader.adapter_cost.name;
    expectation = "migration";
  }
  {
    name = "a bootloader waits five seconds and keeps its files in /boot";
    outcome = filling {
      type = bootloader.settings;
      value = { };
    };
    expectation = {
      menu.timeout = 5;
      files = {
        directory = "/boot/cymenixos";
        mount_point = "/";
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
    name = "a bootloader installs no code on the disk unless it states its installation";
    outcome = bootloader.interface.fields.installation.default;
    expectation = null;
  }
  {
    name = "an interface with the program of its installation conforms";
    outcome = errors bootloader.interface {
      inherit menu files;
      installation = "/grub/bin/grub-bios-installation";
    };
    expectation = [ ];
  }
]
