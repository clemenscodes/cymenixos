# Anti cheat

The port `flavors.(flavor).applications.games.anti_cheat`, an `Option`: the services of the machine
that a protected game reaches to prove that nobody tampers with it, such as the service of Easy
Anti-Cheat Linux v2, which Fortnite requires, a list of adapters side by side, since every game
reaches the service of its own maker: its node selects them by their names in `adapter` and retains
the settings of each under `adapters.<name>`. It is a service of the machine and runs as root, so
it is no role of an account: the flavor states it, and its setting `players` names every account that
may start a protected game, none by default.

```nix
flavors.eac.applications.games.anti_cheat = {
  adapter = [ "easy_anti_cheat" ];
  players = [ "clemens" ];
};
```
