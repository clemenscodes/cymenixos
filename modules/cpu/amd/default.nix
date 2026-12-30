{lib, ...}: {config, ...}: let
  cfg = config.modules;
  mode = cfg.cpu.amd.preferredCores;
in {
  options = {
    modules = {
      cpu = {
        amd = {
          enable = lib.mkEnableOption "Enable AMD CPU settings" // {default = false;};
          preferredCores = lib.mkOption {
            type = lib.types.nullOr (lib.types.enum ["cache" "frequency"]);
            default = null;
            description = "The cores of a processor with 3D V-Cache on one of two dies that the scheduler prefers: those with the larger cache or those with the higher frequency. Null leaves the choice to the firmware.";
          };
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.cpu.enable && cfg.cpu.amd.enable && mode != null) {
    services.udev.extraRules = ''
      SUBSYSTEM=="platform", DRIVER=="amd_x3d_vcache", ATTR{amd_x3d_mode}="${mode}"
    '';
  };
}
