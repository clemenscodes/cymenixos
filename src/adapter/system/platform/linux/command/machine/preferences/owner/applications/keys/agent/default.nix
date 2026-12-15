{ cymenixos, system, ... }:
let
  inherit (cymenixos.legacyPackages.${system}) pinentry-gnome3;
in
cymenixos.lib.${system}.ports.preferences.applications.keys.agent {
  adapter = [ "gnupg" ];
  adapters.gnupg.passphrase.prompt = pinentry-gnome3;
}
