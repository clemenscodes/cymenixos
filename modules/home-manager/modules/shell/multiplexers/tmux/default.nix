{
  pkgs,
  lib,
  ...
}: {config, ...}: let
  cfg = config.modules.shell.multiplexers;
in {
  options = {
    modules = {
      shell = {
        multiplexers = {
          tmux = {
            enable = lib.mkEnableOption "Enable tmux" // {default = false;};
          };
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.tmux.enable) {
    programs = {
      zsh = {
        shellAliases = {
          tls = "tmux ls -F '#{session_name}: [#{pane_current_command}] #{pane_current_path}'";
          tma = "tmux attach -t";
        };
        initContent = lib.mkAfter ''
          if [[ -z "$TMUX" ]] && [[ -n "$DISPLAY" || -n "$WAYLAND_DISPLAY" ]]; then
            exec tmux new-session
          fi
        '';
      };
      tmux = {
        inherit (cfg.tmux) enable;
        clock24 = true;
        baseIndex = 1;
        keyMode = "vi";
        shortcut = "a";
        customPaneNavigationAndResize = true;
        disableConfirmationPrompt = true;
        mouse = true;
        shell = "${pkgs.zsh}/bin/zsh";
        sensibleOnTop = true;
        escapeTime = 10;
        terminal = "tmux-256color";
        historyLimit = 50000;
        plugins = [
          {
            plugin = pkgs.tmuxPlugins.catppuccin;
            extraConfig = ''
              set -g @catppuccin_flavor 'macchiato'
              set -g @catppuccin_window_status_style 'rounded'
              set -g @catppuccin_window_default_fill 'number'
              set -g @catppuccin_window_default_text '#W'
              set -g @catppuccin_window_current_fill 'number'
              set -g @catppuccin_window_current_text '#W#{?window_zoomed_flag, ,}'
              set -g @catppuccin_status_modules_right ""
              set -g @catppuccin_status_modules_left ""
              set -g @catppuccin_status_left_separator ""
              set -g @catppuccin_status_right_separator ""
            '';
          }
          pkgs.tmuxPlugins.yank
        ];
        extraConfig = ''
          set -as terminal-features ",xterm-kitty:RGB"
          set -g focus-events on

          set -g extended-keys on
          set -as terminal-features ",xterm-kitty:extkeys"

          set -g allow-passthrough on
          set -ga update-environment TERM
          set -ga update-environment TERM_PROGRAM
          set -ga update-environment HYPRLAND_INSTANCE_SIGNATURE

          bind -n C-l send-keys C-l

          bind -n C-o send-keys C-o

          set -g prefix M-Escape
          unbind C-a
          bind M-Escape send-prefix

          set -g prefix2 C-b

          bind -n M-h select-pane -L
          bind -n M-j select-pane -D
          bind -n M-k select-pane -U
          bind -n M-l select-pane -R

          bind -n M-H resize-pane -L 5
          bind -n M-J resize-pane -D 5
          bind -n M-K resize-pane -U 5
          bind -n M-L resize-pane -R 5

          bind -n M-v split-window -h -c "#{pane_current_path}"
          bind -n M-x split-window -v -c "#{pane_current_path}"

          bind -n M-t new-window -c "#{pane_current_path}"
          bind -n M-p previous-window
          bind -n M-n next-window
          bind -n M-< swap-window -t -1\; select-window -t -1
          bind -n M-> swap-window -t +1\; select-window -t +1

          bind -n M-z resize-pane -Z
          bind -n M-q confirm-before kill-pane
          bind -n M-s choose-tree -Zs
          bind -n M-e copy-mode

          bind v split-window -h -c "#{pane_current_path}"
          bind s split-window -v -c "#{pane_current_path}"
          bind c new-window -c "#{pane_current_path}"
          bind r source-file ~/.config/tmux/tmux.conf \; display "Config reloaded!"

          bind-key -T copy-mode-vi v send-keys -X begin-selection
          bind-key -T copy-mode-vi C-v send-keys -X rectangle-toggle
          bind-key -T copy-mode-vi y send-keys -X copy-selection-and-cancel
          bind-key -T copy-mode-vi Escape send-keys -X cancel

          set -g status-right ""
          set -g status-left ""
          set -g status-position top

          set -g renumber-windows on

          set -g allow-rename off
          set -g automatic-rename on
          set -g automatic-rename-format '#{pane_current_command}'

          set -g detach-on-destroy off
        '';
      };
    };
  };
}
