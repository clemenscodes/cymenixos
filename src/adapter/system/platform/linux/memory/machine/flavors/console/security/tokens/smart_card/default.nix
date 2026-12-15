{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.security.tokens.smart_card {
  adapter = "pcscd";
}
