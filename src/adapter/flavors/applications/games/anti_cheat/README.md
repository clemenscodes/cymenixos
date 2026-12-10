# Anti cheat

The port `flavors.(flavor).applications.games.anti_cheat`, an `Option`: the service of the machine
that a protected game reaches to prove that nobody tampers with it, such as the service of Easy
Anti-Cheat Linux v2, which Fortnite requires. It is a service of the machine and runs as root, so
it is no role of a person: the flavor states it, and its setting `players` names every account that
may start a protected game, none by default.

```nix
flavors.eac.applications.games.anti_cheat = {
  adapter = "easy_anti_cheat";
  players = [ "clemens" ];
};
```
