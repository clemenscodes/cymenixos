{
  inputs,
  lib,
  ...
}: {
  config,
  system,
  ...
}: let
  cfg = config.modules.io;
  inherit (config.modules.users) user;
  pkgs = import inputs.nixpkgs {
    inherit system;
    config = {
      allowUnfree = true;
    };
  };
  sc0710 = config.boot.kernelPackages.callPackage ./sc0710.nix {};
  sc0710-cli = pkgs.callPackage ./sc0710-cli.nix {};
  sc0710-firmware = pkgs.callPackage ./sc0710-firmware.nix {};
  domainProgram = pkgs.writeShellScript "sc0710-translated-domain" ''
    device=/sys/bus/pci/devices/$1
    group=$(${pkgs.coreutils}/bin/readlink -f "$device/iommu_group")
    if [ -e "$group/type" ] && [ "$(${pkgs.coreutils}/bin/cat "$group/type")" != DMA-FQ ]; then
      if [ -e "$device/driver" ]; then
        echo "$1" > "$device/driver/unbind"
      fi
      echo DMA-FQ > "$group/type"
    fi
    /run/current-system/sw/bin/modprobe sc0710
    if [ ! -e "$device/driver" ]; then
      echo "$1" > /sys/bus/pci/drivers_probe
    fi
  '';
in {
  options = {
    modules = {
      io = {
        elgato = {
          enable =
            lib.mkEnableOption "Enable YUAN/Elgato sc0710 PCIe capture card driver (12ab:0710)"
            // {
              default = false;
            };
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.elgato.enable) {
    boot = {
      extraModulePackages = [sc0710];
      blacklistedKernelModules = ["sc0710"];
    };
    services = {
      udev = {
        extraRules = ''
          ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x12ab", ATTR{device}=="0x0710", RUN+="${domainProgram} %k"
        '';
      };
    };
    hardware = {
      firmware = [sc0710-firmware];
    };
    environment = {
      systemPackages = [
        pkgs.v4l-utils
        pkgs.ffmpeg
        sc0710-cli
      ];
    };
    users = {
      users = {
        ${user} = {
          extraGroups = ["video"];
        };
      };
    };
  };
}
