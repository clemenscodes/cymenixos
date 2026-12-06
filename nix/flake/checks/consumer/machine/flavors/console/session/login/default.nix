{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.session.login {
  adapter = "agetty";
  terminals = [
    "ttyS0"
  ];
}
