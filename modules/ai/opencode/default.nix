{
  pkgs,
  lib,
  ...
}: {config, ...}: let
  cfg = config.modules.ai;
  inherit (config.modules.users) user;
  superpowers = pkgs.callPackage ../superpowers {};
  skillFile = name:
    lib.nameValuePair "opencode/skills/${name}" {
      source = "${superpowers.skills}/${name}";
    };
in {
  options = {
    modules = {
      ai = {
        opencode = {
          enable = lib.mkEnableOption "Install the skills of OpenCode for a local model";
          skills = lib.mkOption {
            type = lib.types.listOf (lib.types.enum superpowers.skillNames);
            default = [];
            description = "The skills of superpowers that the local model may load";
          };
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.opencode.enable) {
    home-manager = {
      users = {
        ${user} = {
          xdg = {
            configFile = lib.listToAttrs (map skillFile cfg.opencode.skills);
          };
        };
      };
    };
  };
}
