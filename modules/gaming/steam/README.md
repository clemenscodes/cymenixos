# Steam

- A game exports `SteamAppId`, `SteamGameId` and `SteamOverlayGameId`. A Steam client started from
  such an environment passes them on to its own processes and then believes that the game runs. The
  launcher of the client drops them, and `steam-run` does not.
- `bin_steam.sh` accepts only `steam` or its own name as the name of its file, so the wrapper calls it
  directly.

## Counter-Strike 2

- The launch options are in `localconfig.vdf`. An activation and `cs2-toggle` write them, so
  gamescope wraps the game and not Steam. They apply after the next start of Steam.
- Steam starts the options without the PATH of the system, so wrappers are named by store path.
- `kill-cs2` ends the game with the wrappers of Steam, so Steam allows a new start at once.
- `cs2-toggle` starts the game, or ends it while it runs.
- `nulls.cfg` lets the last pressed movement key win. `autoexec.cfg` loads it before the binds that use
  its aliases.
- The window rule disables the inhibition of shortcuts, because SDL grabs the keyboard in fullscreen.
