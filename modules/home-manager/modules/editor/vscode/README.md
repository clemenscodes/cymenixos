# Visual Studio Code

- The order of the activity bar is no setting. It is an array in the state database, and an activation
  writes it. A running instance overwrites it when it ends.
- Views moved out of the explorer leave it empty and hidden, so the same activation returns them.
- `mutableFileCleanup` removes `settings.json` until the extensions are linked. A running instance
  then sees no themes and writes its fallback. `vscodeSettingsRestore` writes the declared settings
  again after that, and keys that Code added remain.
- Code does not recognize Hyprland as a desktop, so its package names the keyring.
- The server of rust-analyzer comes with the extension, because an older one of a toolchain refuses
  newer settings.
- vscode-neovim loads the configuration of cymenixvim, and `whichkey.bindings` comes from the binds
  of cymenixvim, so both editors share them.
- `remote.SSH.defaultExtensions` lets the server fetch every extension from the marketplace. Code would
  otherwise copy extensions from the store, which is read only, and fail. `powerpc-syntax` is not
  in the marketplace.
