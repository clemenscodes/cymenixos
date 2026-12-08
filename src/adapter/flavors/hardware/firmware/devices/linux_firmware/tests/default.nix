{ cymenixos, ... }:
let
  inherit (builtins)
    derivation
    elemAt
    head
    match
    ;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/hardware/firmware/devices";
  inherit (node.adapters) linux_firmware;
  firmware = derivation {
    name = "firmware-1.0";
    system = "x86_64-linux";
    builder = "/bin/sh";
  };
  outcome =
    value:
    linux_firmware.implementation {
      node = { };
      settings = filling {
        type = linux_firmware.settings;
        inherit value;
      };
      contributions = [ ];
      dependencies = { };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  programs = value: (head (outcome value).contributions).value.programs;
  initramfs_firmware =
    value: (elemAt (outcome value).contributions 1).value.firmware;
  package_name =
    path: head (match "/nix/store/[a-z0-9]+-(.*)-[0-9][^/-]*" "${path}");
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = linux_firmware.settings;
        inherit value;
      }
    );
in
[
  {
    name = "linux_firmware contributes to the hierarchy and to the initramfs";
    outcome =
      map (contribution: contribution.receiver.key)
        (outcome { }).contributions;
    expectation = [
      "flavors.(flavor).base.hierarchy"
      "flavors.(flavor).startup.initramfs"
    ];
  }
  {
    name = "the initramfs receives the same packages of firmware as the hierarchy";
    outcome = initramfs_firmware { packages = [ firmware ]; };
    expectation = [ "${firmware}" ];
  }
  {
    name = "the firmware of the kernel is the default package of firmware";
    outcome = map package_name (programs { });
    expectation = [ "linux-firmware" ];
  }
  {
    name = "the packages that a configuration states replace the default";
    outcome = map package_name (programs {
      packages = [ firmware ];
    });
    expectation = [ "firmware" ];
  }
  {
    name = "a package of firmware that is a text is refused";
    outcome = setting_variants { packages = [ "linux-firmware" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting that linux_firmware does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
]
