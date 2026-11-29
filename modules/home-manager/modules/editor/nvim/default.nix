{
  inputs,
  pkgs,
  lib,
  ...
}: {
  osConfig,
  config,
  system,
  ...
}: let
  cfg = config.modules.editor;
  nvim = inputs.cymenixvim.packages.${system}.default;
in {
  options = {
    modules = {
      editor = {
        nvim = {
          enable = lib.mkEnableOption "Enable nvim" // {default = false;};
          configuration = lib.mkOption {
            type = lib.types.str;
            default = "${config.home.homeDirectory}/.local/src/cymenixvim";
            description = ''
              The checkout of cymenixvim that ~/.config/nvim links to, so its Lua stays
              writable and a change is tried with :restart instead of a rebuild. Where the
              checkout is missing, the package starts with its own copy in the store.
            '';
          };
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.nvim.enable) {
    xdg = {
      configFile = {
        nvim = {
          source = config.lib.file.mkOutOfStoreSymlink cfg.nvim.configuration;
        };
      };
    };
    home = {
      packages = [nvim];
      persistence = lib.mkIf osConfig.modules.boot.enable {
        "${osConfig.modules.boot.impermanence.persistPath}" = {
          directories = [
            ".local/state/nvim"
            ".local/share/nvim"
            ".cache/nvim"
          ];
        };
      };
    };
    programs = {
      zsh = {
        shellAliases = {
          nvim = "${nvim}/bin/nvim";
          vim = "${nvim}/bin/nvim";
          vi = "${nvim}/bin/nvim";
        };
      };
    };
  };
}
