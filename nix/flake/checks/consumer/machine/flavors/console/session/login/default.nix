{ cymenixos, ... }:
cymenixos.settings.flavors.session.login {
  adapter = "agetty";
  terminals = [
    "ttyS0"
  ];
}
