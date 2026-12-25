{
  inputs,
  lib,
  pkgs,
  ...
}: {
  config,
  osConfig,
  ...
}: let
  cfg = config.modules.editor;
  vscodeCfg = config.programs.vscode;
  vscodePname = vscodeCfg.package.pname;
  configDir =
    {
      "vscode" = "Code";
      "vscode-insiders" = "Code - Insiders";
      "vscodium" = "VSCodium";
    }.${
      vscodePname
    };
  userDir = "${config.xdg.configHome}/${configDir}/User";
  configFilePath = "${userDir}/settings.json";
  tasksFilePath = "${userDir}/tasks.json";
  keybindingsFilePath = "${userDir}/keybindings.json";
  snippetDir = "${userDir}/snippets";
  pathsToMakeWritable = lib.flatten [
    (lib.optional (vscodeCfg.profiles.default.userTasks != {}) tasksFilePath)
    (lib.optional (vscodeCfg.profiles.default.userSettings != {}) configFilePath)
    (lib.optional (vscodeCfg.profiles.default.keybindings != []) keybindingsFilePath)
    (lib.optional (vscodeCfg.profiles.default.globalSnippets != {})
      "${snippetDir}/global.code-snippets")
    (lib.mapAttrsToList (language: _: "${snippetDir}/${language}.json")
      vscodeCfg.profiles.default.languageSnippets)
  ];
in {
  imports = [
    (import ./keybindings.nix {inherit inputs pkgs lib;})
    (import ./settings.nix {inherit inputs pkgs lib;})
    (import ./extensions.nix {inherit inputs pkgs lib;})
  ];
  options = {
    modules = {
      editor = {
        vscode = {
          enable = lib.mkEnableOption "Enable VSCode" // {default = false;};
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.vscode.enable) {
    home = {
      # VSCode has no setting for the activity bar order, it lives in its state database
      # as the position in this array, the order fields are overwritten by the extensions.
      # Takes effect when VSCode is closed during activation, a running instance overwrites it on exit.
      activation.vscodeActivityBarOrder = inputs.home-manager.lib.hm.dag.entryAfter ["writeBoundary"] ''
        db="${userDir}/globalStorage/state.vscdb"
        key="workbench.activity.pinnedViewlets2"
        if [ -f "$db" ]; then
          current=$(${pkgs.sqlite}/bin/sqlite3 "$db" "select value from ItemTable where key = '$key';")
          if [ -n "$current" ]; then
            updated=$(printf '%s' "$current" | ${pkgs.jq}/bin/jq -c '
              ["workbench.view.explorer",
               "workbench.view.search",
               "workbench.view.extension.test",
               "workbench.view.debug",
               "workbench.view.scm",
               "workbench.view.extension.containersView",
               "workbench.view.extension.dockerView"] as $first
              | sort_by(.id as $id
                  | ($first | index($id)) as $i
                  | if $i != null then $i
                    elif $id == "workbench.view.extension.moonConsole" then 998
                    elif $id == "workbench.view.extensions" then 999
                    else 100
                    end)')
            run ${pkgs.sqlite}/bin/sqlite3 "$db" "update ItemTable set value = '$updated' where key = '$key';"
          fi
          # Dragging the file view out of the explorer leaves the explorer empty and hidden,
          # move every view of that container back so the explorer is the first tab again.
          views=$(${pkgs.sqlite}/bin/sqlite3 "$db" "select value from ItemTable where key = 'views.customizations';")
          if [ -n "$views" ]; then
            updated=$(printf '%s' "$views" | ${pkgs.jq}/bin/jq -c '
              .viewLocations["workbench.explorer.fileView"] as $c
              | if $c != null and $c != "workbench.view.explorer"
                then .viewLocations |= with_entries(select(.value != $c))
                  | del(.viewContainerLocations[$c])
                else .
                end')
            run ${pkgs.sqlite}/bin/sqlite3 "$db" "update ItemTable set value = '$updated' where key = 'views.customizations';"
          fi
        fi
      '';
      # mutableFileCleanup takes settings.json away until linkGeneration has swapped the extension
      # links. A running VS Code sees neither the file nor its theme extensions in that moment and
      # writes its fallback back, without workbench.colorTheme and workbench.iconTheme. While it
      # runs, the declared settings go back over the file once it has settled, and keys VS Code
      # added itself stay.
      activation.vscodeSettingsRestore = inputs.home-manager.lib.hm.dag.entryAfter ["linkGeneration" "mutableFileGeneration"] ''
        live=${lib.escapeShellArg configFilePath}
        declared=${config.home.file.${configFilePath}.source}
        if [ -z "''${DRY_RUN_CMD:-}" ] && [ -f "$live" ] && ${pkgs.procps}/bin/pgrep -u "$USER" -x code >/dev/null; then
          sleep 10
          if ${pkgs.jq}/bin/jq -s '.[0] * .[1]' "$live" "$declared" > "$live.restore"; then
            mv "$live.restore" "$live"
          else
            rm -f "$live.restore"
          fi
        fi
      '';
      file = lib.genAttrs pathsToMakeWritable (_: {
        force = true;
        mutable = true;
      });
      persistence = lib.mkIf osConfig.modules.boot.enable {
        "${osConfig.modules.boot.impermanence.persistPath}" = {
          directories = [
            ".vscode"
            ".config/Code"
          ];
        };
      };
    };
    programs = {
      vscode = {
        enable = true;
        # Hyprland is no desktop VS Code recognizes, so it cannot pick a keyring on its own.
        package = pkgs.vscode.override {
          commandLineArgs = "--password-store=gnome-libsecret";
        };
      };
    };
  };
}
