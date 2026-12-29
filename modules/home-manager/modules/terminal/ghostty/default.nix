{lib, ...}: {config, ...}: let
  cfg = config.modules.terminal;
in {
  options = {
    modules = {
      terminal = {
        ghostty = {
          enable = lib.mkEnableOption "Enable ghostty" // {default = false;};
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.ghostty.enable) {
    programs = {
      ghostty = {
        inherit (cfg.ghostty) enable;
        clearDefaultKeybinds = true;
        enableZshIntegration = config.modules.shell.zsh.enable;
        installVimSyntax = config.modules.editor.nvim.enable;
      };
    };
  };
}
