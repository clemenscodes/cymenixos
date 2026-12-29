{lib, ...}: {config, ...}: let
  cfg = config.modules.io;
in {
  options = {
    modules = {
      io = {
        firmware = {
          enable =
            lib.mkEnableOption "Firmware updates via fwupd (LVFS)";
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.firmware.enable) {
    services.fwupd.enable = true;
    security.polkit.extraConfig = ''
      polkit.addRule(function(action, subject) {
        if (action.id === "org.freedesktop.fwupd.refresh-remote" &&
            subject.user === "fwupd-refresh") {
          return polkit.Result.YES;
        }
      });
    '';
  };
}
