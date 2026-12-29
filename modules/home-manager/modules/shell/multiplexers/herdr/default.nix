{
  inputs,
  pkgs,
  lib,
  ...
}: {
  osConfig,
  config,
  ...
}: let
  cfg = config.modules.shell.multiplexers;
  inherit (pkgs) herdr;
  herdr-ls = pkgs.writeShellApplication {
    name = "herdr-ls";
    runtimeInputs = [herdr pkgs.jq];
    text = ''
      herdr session list --json | jq -r '.sessions[] | [.name, .running] | @tsv' |
        while IFS=$'\t' read -r name running; do
          if [ "$running" != true ]; then
            echo "$name: (stopped)"
            continue
          fi
          echo "$name:"
          herdr --session "$name" api snapshot | jq -r '
            .result.snapshot as $snap
            | ($snap.workspaces | map({key: .workspace_id, value: .label}) | from_entries) as $ws
            | $snap.panes[]
            | "  \($ws[.workspace_id]) [\(.display_agent // .agent // "shell")] \(.foreground_cwd // .cwd)"
          '
        done
    '';
  };
in {
  options = {
    modules = {
      shell = {
        multiplexers = {
          herdr = {
            enable = lib.mkEnableOption "Enable herdr" // {default = false;};
          };
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.herdr.enable) {
    assertions = [
      {
        assertion = !cfg.tmux.enable;
        message = "modules.shell.multiplexers.herdr and modules.shell.multiplexers.tmux both define the tma/tls aliases; enable only one of them";
      }
    ];
    home = {
      persistence = lib.mkIf osConfig.modules.boot.enable {
        "${osConfig.modules.boot.impermanence.persistPath}" = {
          directories = [
            ".config/herdr"
            ".local/state/herdr"
          ];
        };
      };
      packages = [herdr herdr-ls];
      activation.herdrSidebarSectionSplit = inputs.home-manager.lib.hm.dag.entryAfter ["writeBoundary"] ''
        for preferences in "${config.xdg.stateHome}"/herdr/client-shell/*.json; do
          [ -f "$preferences" ] || continue
          updated=$(${pkgs.jq}/bin/jq 'del(.sidebar_section_split)' "$preferences")
          printf '%s\n' "$updated" > "$preferences"
        done
      '';
    };
    programs = {
      zsh = {
        shellAliases = {
          tls = "herdr-ls";
        };
        initContent = lib.mkAfter ''
          tma() {
            if (( $# )); then
              herdr session attach "$1"
            else
              herdr
            fi
          }

          if [[ -n "$HERDR_PANE_ID" && -z "$WAYLAND_DISPLAY" ]]; then
            for socket in "$XDG_RUNTIME_DIR"/wayland-<->(N=); do
              export WAYLAND_DISPLAY=$socket:t
              unset SSH_CONNECTION SSH_CLIENT SSH_TTY
              break
            done
            for socket in /tmp/.X11-unix/X<->(N=); do
              export DISPLAY=:''${socket:t:s/X/}
              break
            done
          fi
          if [[ -n "$HERDR_PANE_ID" && -z "$HYPRLAND_INSTANCE_SIGNATURE" ]]; then
            for socket in "$XDG_RUNTIME_DIR"/hypr/*/.socket.sock(N=om); do
              export HYPRLAND_INSTANCE_SIGNATURE=$socket:h:t
              break
            done
          fi

          if [[ -z "$HERDR_PANE_ID" ]] && [[ -n "$DISPLAY" || -n "$WAYLAND_DISPLAY" ]]; then
            exec herdr
          fi
        '';
      };
    };
    xdg = {
      configFile = {
        "herdr/config.toml" = {
          text = ''
            onboarding = false

            [theme]
            name = "catppuccin"

            [update]
            version_check = false

            [ui]
            sidebar_start_collapsed = true
            sidebar_collapsed_mode = "hidden"
            confirm_close = false

            [ui.sidebar.agents]
            rows = [
              ["state_icon", "workspace", "tab", "machine"],
              ["agent"],
            ]

            [keys]
            navigate_workspace_up = "k"
            navigate_workspace_down = "j"
            help = ["prefix+?", "alt+?"]
            new_workspace = ["prefix+shift+n", "alt+shift+n", "alt+enter"]
            new_worktree = ["prefix+shift+g", "alt+shift+g"]
            rename_workspace = ["prefix+shift+w", "alt+shift+w"]
            close_workspace = ["prefix+shift+d", "alt+shift+d"]
            reload_config = ["prefix+shift+r", "alt+shift+r"]
            open_notification_target = ["prefix+o", "alt+o"]
            rename_tab = ["prefix+shift+t", "alt+shift+t"]
            close_tab = ["prefix+shift+x", "alt+shift+x"]
            rename_pane = ["prefix+shift+p", "alt+shift+p"]
            resize_mode = ["prefix+r", "alt+r"]
            toggle_sidebar = ["prefix+b", "alt+b"]
            workspace_picker = ["prefix+w", "alt+w"]
            switch_tab = ["prefix+1..9", "alt+1..9"]
            cycle_pane_next = ["prefix+tab", "alt+j", "alt+l"]
            cycle_pane_previous = ["prefix+shift+tab", "alt+k", "alt+h"]
            resize_pane_left = "alt+shift+h"
            resize_pane_down = "alt+shift+j"
            resize_pane_up = "alt+shift+k"
            resize_pane_right = "alt+shift+l"
            split_vertical = ["prefix+v", "alt+v"]
            split_horizontal = ["prefix+minus", "alt+minus", "alt+x"]
            new_tab = ["prefix+c", "alt+c"]
            previous_tab = ["prefix+p", "alt+shift+tab"]
            previous_agent = "alt+shift+a"
            next_tab = ["prefix+n", "alt+tab"]
            next_agent = "alt+a"
            zoom = ["prefix+z", "alt+f"]
            close_pane = ["prefix+x", "alt+q"]
            goto = ["prefix+g", "alt+g", "alt+s"]
            copy_mode = ["prefix+[", "alt+[", "alt+e"]
          '';
        };
      };
    };
  };
}
