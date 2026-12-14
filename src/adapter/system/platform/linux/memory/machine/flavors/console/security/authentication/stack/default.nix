{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.security.authentication.stack {
  adapter = "linux_pam";
}
