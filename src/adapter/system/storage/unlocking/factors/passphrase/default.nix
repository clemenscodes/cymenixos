{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatMap
    filter
    head
    listToAttrs
    match
    ;
  inherit (cymenixos)
    adapter
    cost
    packages
    ports
    structure
    type
    ;
  inherit (packages.lib) unique;
  flavor_name = key: head (match "([^.]*)[.].*" key);
  secret_name = "unlocking/passphrase";
in
adapter {
  port = ports.system.storage.unlocking.factors;
  name = "passphrase";
  dependencies.secrets = type.required_map (
    type.adapter ports.flavors.security.secrets
  );
  settings = structure "passphrase" {
    passphrase = structure.field (type.option cymenixos.secrets.structures.secret) {
      default = null;
      cost = cost.activation;
    };
  };
  implementation =
    { settings, dependencies, ... }:
    let
      keys = attrNames dependencies.secrets;
      flavor_names = unique (map flavor_name keys);
      flavor_publications =
        flavor:
        let
          flavor_presence = key: flavor_name key == flavor;
          publication_entry = key: {
            name = key;
            value = dependencies.secrets.${key};
          };
        in
        listToAttrs (map publication_entry (filter flavor_presence keys));
      flavor_reading =
        flavor:
        cymenixos.secrets.reading {
          publications = flavor_publications flavor;
          path = [
            "adapters"
            "passphrase"
            "passphrase"
          ];
          name = secret_name;
          source = settings.passphrase;
        };
      readings =
        if settings.passphrase == null then [ ] else map flavor_reading flavor_names;
    in
    {
      errors = unique (concatMap (reading: reading.errors) readings);
      interface.key = {
        origin = "console";
        path = null;
        source = settings.passphrase;
        secret_name = if settings.passphrase == null then null else secret_name;
        decryption = if readings == [ ] then null else (head readings).decryption;
      };
    };
}
