# RPCS3

## Package

- The revision is pinned here because the version of the RPCN protocol is compiled into the client, as
  `RPCN_PROTOCOL_VERSION` in `rpcs3/Emu/NP/rpcn_client.cpp`, and the server refuses every other one.
  When the console no longer signs in to PSN, the log of the emulator names both versions
  (`Server returned protocol version`), once `Silence All Logs` of the game is off. Then the pin moves
  to a revision with the version of the server.
- `version` comes from `rpcs3_version.cpp`. `postCheckout` fetches the submodules that nixpkgs fetches,
  since a recursive checkout is several gigabytes that nothing compiles. `preConfigure` repeats that
  of nixpkgs for our revision, which an override does not adopt.
- `ffmpeg-9-pix-fmts.patch` of nixpkgs is dropped by name, because this revision contains it. A new
  patch of nixpkgs still applies, or fails where everybody sees it.
- `app-id.patch` gives the window an identifier, without which no taskbar can assign it to its desktop
  entry.
- `unattended-install.patch` confirms the four dialogs of an installation under `RPCS3_UNATTENDED`,
  because RPCS3 installs firmware and packages only through its window.

## Declared files

Every declared file is a real copy that each switch writes again (`rpcs3File`). RPCS3 writes its
configuration back, which it cannot do to a symlink into the store. `force` is set because Home
Manager would otherwise back up the file, find its older backup on the next switch and end the
activation. Icons remain symlinks, because RPCS3 only reads them. `GuiConfigs` links every file by
itself, so RPCS3 can write its `CurrentSettings.ini` beside them.

- `config.yml` applies to every game without a configuration of its own. It equals the defaults of
  RPCS3 apart from the anisotropic filter, which is at its maximum. Tuning belongs to a game. The
  scheduler of threads remains as it is, because its table knows only the families Zen to Zen 3.
- `custom_configs` names a file after the serial of a game.
- `patches/<serial>_patch.yml` contains the patches of one game that the community database lacks.
  RPCS3 loads it for that title alone, so two games never overwrite each other.
- `patch.yml` is the community database and states which patches exist. `patch_config.yml` states which
  of them are on. A patch applies only when the hash of the binary, the serial and the version agree
  with an entry. A wrong name is ignored without a word. The file is composed of plain strings, since
  an indented string of Nix loses the indentation that YAML needs.
- `games.yml` maps a serial to the directory of a disc outside of `dev_hdd0`. It is declared as a
  whole and never appended to, because RPCS3 writes it without a final line break, and one damaged
  line lets RPCS3 discard the whole file. It names the link below `~/Games`, so the disk of the dump
  appears nowhere else.
- `rpcn.yml` contains the account, the password and the list of servers, so it is a secret of sops as
  a whole. RPCS3 cannot store its login token there and logs in with the password each time.
- `gamecontrollerdb.txt` states the mapping that SDL would guess for the pad of JoyMouse.
- `.cache/rpcs3/cache` persists the compiled shaders and the code of the recompilers. The rest of the
  cache does not persist, because an old lock file prevents the start.

## Provisioning

The service installs firmware, updates and packages before the first start.

- `CurrentSettings.ini` receives its keys before every run, because RPCS3 writes the file itself. Two
  of them suppress the messages of success, which would wait for a click.
- RPCS3 does not end after an installation, so its log decides: the expected number of lines of
  success, or an error. `Cannot install` means that the base of an update is not installed.
- All instances write one log, so `setsid` starts each as the leader of a process group, and ending
  the group ends RPCS3 and Xvfb.
- One start installs a whole directory. RPCS3 does not descend into subdirectories, so the script
  passes each of them.
- A replaced `EBOOT.BIN` of a mod is copied after the update and on every run. A game whose files are
  absent is skipped, so it can be declared before its dump exists.

## Games

A game is an entry of `games`. The hashes and versions come from the entry of `patch.yml` for the
serial of the dump. Location, hash and version can be overridden without `mkForce`, because they
belong to a dump. Two enabled games may not share a serial, since every file and the slot of the
update are named after it, and an assertion refuses that.

- `uncharted2`: "Fix deferred mesh stats crash" is our own patch, explained in
  `games/uncharted2/patch.yml`. Without it a session ends with an access violation after a while. A
  higher frame rate makes the crash more frequent, but is not its cause.
- `uncharted3` is the Game of the Year disc, BCES01670. Its update must be the one for this serial and
  not the one for BCES01175. "Disable in-built MLAA" is what makes a higher resolution work, and
  "Performance (WCB)" regains the cost of Write Color Buffers.
- `tlou`: the patches are for 01.11, so they apply once the update is installed. `patch.yml` writes
  "trimming" with a lower case t here.
- `gta5` runs at 01.06, the oldest update that Sony serves. The database knows only other versions, so
  `games/gta5/patch.yml` contains the relocated addresses. "60 FPS" sets the limit to half of the
  vblank rate and needs `Vblank Rate: 120` in `games/gta5/config.yml`. The title must be written as in
  the patch file, with the brackets.
- `gta5rev` is the same disc at 01.27 with the executable of the RE:V modification. No patch knows its
  hash, so its list is empty. A host that the local server does not name resolves for real.

## Input

JoyMouse is a virtual pad, so the dead zones, the anti dead zone and the multiplier are neutral.
The sensitivity belongs to JoyMouse, and its `deadzone_compensation` acts radially, whereas RPCS3
compensates per axis and makes small circles jagged.

Both sticks use a squircling factor of 2400. JoyMouse emits a circle, which reaches only 70.7 percent
per axis on a diagonal. RPCS3 computes `(1 + sin(2a)^2 / (factor / 1000)) * length`, and with 2400 a
diagonal reaches the corner, so a character runs and a diagonal aim turns as far as a straight one.
The angle does not change.
