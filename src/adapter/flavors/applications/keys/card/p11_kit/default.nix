{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    process
    structure
    type
    ;
  inherit (packages)
    coreutils
    lib
    p11-kit
    writeShellApplication
    yubico-piv-tool
    ;
  inherit (lib) getExe optional;
  inherit (builtins) attrValues catAttrs concatLists;
  inherit (ports) preferences;
  card_token = "pkcs11:model=YubiKey%20YK5";
  card_server = writeShellApplication {
    name = "card-server";
    runtimeInputs = [
      coreutils
      p11-kit.bin
    ];
    text = ''
      server_directory="/run/user/$(id -u)/p11-kit"
      install --directory --mode 0700 "$server_directory"
      rm --force "$server_directory/pkcs11"
      exec p11-kit server --foreground \
        --provider ${yubico-piv-tool}/lib/libykcs11.so \
        --name "$server_directory/pkcs11" ${card_token}
    '';
  };
  forwarded_directories = writeShellApplication {
    name = "card-forwarded-directories";
    runtimeInputs = [ coreutils ];
    text = ''
      for card_name in "$@"; do
        install --directory --mode 0700 "/run/user/$(id -u)/p11-kit-remote/$card_name"
      done
      exec sleep infinity
    '';
  };
in
adapter {
  port = ports.flavors.applications.keys.card;
  name = "p11_kit";
  receivers = [ preferences ];
  dependencies = {
    remote_shells = type.map (type.adapter ports.flavors.applications.remote.shell);
  };
  settings = structure "p11_kit" { };
  implementation =
    { dependencies, ... }:
    let
      remote_shells = attrValues dependencies.remote_shells;
      forwarded_cards = concatLists (catAttrs "aliases" remote_shells);
      server_service = {
        name = "card_server";
        invocation = process.invocation (getExe card_server) [ ];
      };
      directory_service = {
        name = "card_forwarded_directories";
        invocation = process.invocation (getExe forwarded_directories) forwarded_cards;
      };
    in
    {
      contributions = [
        (contribution preferences {
          session.services.login = [
            server_service
          ]
          ++ optional (forwarded_cards != [ ]) directory_service;
        })
      ];
    };
}
