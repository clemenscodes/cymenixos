{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.security.tokens.hardware_token {
  adapter = [ "yubikey" ];
  adapters.yubikey.notifications = false;
}
