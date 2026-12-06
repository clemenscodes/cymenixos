{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.session {
  login = ./login;
}
