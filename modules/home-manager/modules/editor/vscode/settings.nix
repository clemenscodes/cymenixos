{
  inputs,
  pkgs,
  lib,
  ...
}: {config, ...}: let
  cfg = config.modules.editor;
in {
  config = lib.mkIf (cfg.enable && cfg.vscode.enable) {
    programs = {
      vscode = {
        profiles = {
          default = {
            enableExtensionUpdateCheck = false;
            enableUpdateCheck = false;
            userSettings = {
              "angular.forceStrictTemplates" = true;
              "chat.agent.enabled" = false;
              "chat.commandCenter.enabled" = false;
              "chat.disableAIFeatures" = true;
              "chat.editor.fontFamily" = "Iosevka Nerd Font";
              "css.lint.unknownAtRules" = "ignore";
              "debug.terminal.clearBeforeReusing" = true;
              "debug.console.fontFamily" = "Iosevka Nerd Font";
              "dioxus.formatOnSave" = "followFormatOnSave";
              "editor.formatOnSave" = true;
              "editor.suggestSelection" = "first";
              "editor.scrollbar.horizontal" = "hidden";
              "editor.scrollbar.vertical" = "hidden";
              "editor.cursorBlinking" = "solid";
              "editor.fontFamily" = "Iosevka Nerd Font";
              "editor.fontLigatures" = true;
              "editor.linkedEditing" = true;
              "editor.fontSize" = 17;
              "editor.letterSpacing" = -0.5;
              "editor.snippetSuggestions" = "top";
              "editor.inlineSuggest.fontFamily" = "Iosevka Nerd Font";
              "editor.inlayHints.fontFamily" = "Iosevka Nerd Font";
              "editor.codeLensFontFamily" = "Iosevka Nerd Font";
              "editor.inlayHints.enabled" = "off";
              "editor.minimap.enabled" = false;
              "editor.tokenColorCustomizations" = {
                "textMateRules" = [
                  {
                    "name" = "No italics";
                    "scope" = [
                      "comment"
                      "comment.line.shebang"
                      "comment.line.shebang constant.language"
                      "comment.line.shebang punctuation.definition.comment"
                      "entity.name.class"
                      "entity.name.enum"
                      "entity.name.function"
                      "entity.name.function.decorator.python"
                      "entity.name.function.macro.rust"
                      "entity.name.impl.rust"
                      "entity.name.struct"
                      "entity.name.trait.rust"
                      "entity.name.type"
                      "entity.name.type.lifetime"
                      "entity.other.inherited-class"
                      "meta.annotation.rust"
                      "meta.annotation.rust punctuation"
                      "meta.attribute.rust"
                      "meta.function-call.constructor"
                      "meta.function-call.method"
                      "meta.function.parameters"
                      "meta.indexed-name.python"
                      "meta.item-access.python"
                      "meta.macro.rust support.function.rust"
                      "meta.shebang.shell"
                      "meta.string meta.interpolation.parameter.shell variable.other.readwrite"
                      "meta.type"
                      "meta.type-alias"
                      "punctuation.decorator.ts"
                      "punctuation.definition.attribute.rust"
                      "punctuation.definition.comment"
                      "punctuation.definition.comment.shebang.shell"
                      "punctuation.definition.decorator.python"
                      "storage.modifier.lifetime.rust"
                      "storage.type.haskell"
                      "storage.type.string.python"
                      "support.class"
                      "support.function"
                      "support.function.macro.julia"
                      "support.function.magic.python"
                      "support.function.misc"
                      "support.macro.rust"
                      "support.type"
                      "variable.function"
                      "variable.language.special.self.python"
                      "variable.other.member.definition.haskell"
                      "variable.other.member.haskell"
                      "variable.parameter"
                      "variable.parameter.function.language.special.self.python"
                    ];
                    "settings" = {
                      "fontStyle" = "";
                    };
                  }
                ];
              };
              "editor.semanticTokenColorCustomizations" = {
                "rules" = {
                  "enum:haskell" = {"italic" = false;};
                  "type:haskell" = {"italic" = false;};
                  "property:haskell" = {"italic" = false;};
                };
              };
              "eslint.format.enable" = false;
              "eslint.lintTask.options" = "";
              "explorer.confirmDelete" = false;
              "explorer.confirmDragAndDrop" = false;
              "extensions.experimental.affinity" = {
                "asvetliakov.vscode-neovim" = 1;
              };
              "extensions.ignoreRecommendations" = true;
              "files.autoSave" = "off";
              "files.autoSaveDelay" = 300;
              "files.eol" = "\n";
              "git.ignoreLimitWarning" = true;
              "git.ignoreMissingGitWarning" = true;
              "git.openRepositoryInParentFolders" = "never";
              "javascript.updateImportsOnFileMove.enabled" = "always";
              "jestrunner.codeLensSelector" = "**/*.{test,spec,it-spec,e2e-spec,e2e,it}.{js,jsx,ts,tsx}";
              "nixEnvSelector.suggestion" = false;
              "nixEnvSelector.useFlakes" = true;
              "redhat.telemetry.enabled" = false;
              "scm.inputFontFamily" = "Iosevka NF";
              "security.workspace.trust.untrustedFiles" = "open";
              "security.workspace.trust.banner" = "never";
              "terminal.integrated.scrollback" = 50000;
              "terminal.integrated.persistentSessionScrollback" = 10000;
              "terminal.integrated.allowMnemonics" = true;
              "terminal.integrated.copyOnSelection" = true;
              "terminal.external.linuxExec" = "kitty";
              "terminal.integrated.fontFamily" = "Iosevka NF";
              "terminal.integrated.macOptionIsMeta" = true;
              "terminal.integrated.cursorBlinking" = true;
              "terminal.explorerKind" = "external";
              "terminal.integrated.altClickMovesCursor" = false;
              "terminal.integrated.env.linux" = {};
              "terminal.integrated.smoothScrolling" = true;
              "terminal.integrated.shellIntegration.history" = 1000;
              "terminal.integrated.fontLigatures.enabled" = true;
              "terminal.integrated.enableMultiLinePasteWarning" = "never";
              "terminal.integrated.profiles.linux" = {
                zsh = {
                  path = "/bin/zsh";
                  args = ["-l" "-i"];
                };
              };
              "testing.resultsView.layout" = "treeLeft";
              "testing.alwaysRevealTestOnStateChange" = true;
              "testing.coverageToolbarEnabled" = true;
              "testing.followRunningTest" = true;
              "testing.showAllMessages" = true;
              "typescript.updateImportsOnFileMove.enabled" = "always";
              # Use the server shipped with the rust-analyzer extension instead of the one from a
              # project toolchain: an older toolchain server rejects settings of the newer extension
              # (e.g. inlayHints.implicitDrops.enable = "never" where it expects a boolean).
              "rust-analyzer.server.path" = "${pkgs.vscode-marketplace.rust-lang.rust-analyzer}/share/vscode/extensions/rust-lang.rust-analyzer/server/rust-analyzer";
              "vscode-neovim.logOutputToConsole" = true;
              # The own configuration of cymenixvim, which starts its VSCode program inside vscode-neovim.
              "vscode-neovim.neovimClean" = false;
              "vscode-neovim.neovimExecutablePaths.linux" = "${inputs.cymenixvim.packages.${pkgs.stdenv.hostPlatform.system}.default}/bin/nvim";
              "vsicons.dontShowNewVersionMessage" = true;
              "vs-kubernetes" = {
                "vs-kubernetes.crd-code-completion" = "disabled";
              };
              "workbench.startupEditor" = "none";
              # Nix-installed extensions lack gallery metadata, so VS Code would copy the
              # read-only store copy to an SSH host and fail. The server fetches every
              # declared extension from the marketplace itself; powerpc-syntax is not there.
              "remote.SSH.defaultExtensions" =
                map (e: e.vscodeExtUniqueId)
                (lib.remove pkgs.vscode-powerpc-syntax config.programs.vscode.profiles.default.extensions);
              "workbench.iconTheme" = lib.mkDefault "vscode-icons";
              "workbench.colorTheme" = lib.mkDefault "One Dark Darker";
              "whichkey.sortOrder" = "alphabetically";
              # Generated from the binding catalog of cymenixvim, so both editors share their bindings.
              "whichkey.bindings" = inputs.cymenixvim.lib.whichKeyBindings;
            };
          };
        };
      };
    };
  };
}
