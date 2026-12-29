{lib, ...}: {config, ...}: let
  cfg = config.modules.io;
in {
  options = {
    modules = {
      io = {
        ftdi = {
          enable = lib.mkEnableOption "Enable user access to FTDI MPSSE USB bridges for SPI, I2C, and JTAG host tools" // {default = false;};
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.ftdi.enable) {
    services = {
      udev = {
        extraRules = ''
          SUBSYSTEM=="usb", ATTRS{idVendor}=="0403", ATTRS{idProduct}=="6010", MODE="0666"
          SUBSYSTEM=="usb", ATTRS{idVendor}=="0403", ATTRS{idProduct}=="6011", MODE="0666"
          SUBSYSTEM=="usb", ATTRS{idVendor}=="0403", ATTRS{idProduct}=="6014", MODE="0666"
        '';
      };
    };
  };
}
