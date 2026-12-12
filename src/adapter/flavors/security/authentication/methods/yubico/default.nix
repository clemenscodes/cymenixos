{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos.packages) yubico-pam writeText;
  inherit (cymenixos)
    adapter
    contribution
    error
    ports
    structure
    type
    ;
  inherit (structure) field list_field;
  key_file = "/etc/yubikey_mappings";
  registration = structure "yubico registration" {
    account = field type.text { };
    identifiers = field (type.list type.text) { };
  };
  client = structure "yubico client" {
    identifier = field type.text { };
    registrations = field (type.list registration) { };
    servers = list_field type.text;
  };
  modes = [
    "client"
    "challenge_response"
  ];
  settings = structure "yubico" {
    mode = field (type.enumeration modes) { default = "client"; };
    client = field (type.option client) { default = null; };
  };
  registration_line =
    entry: concatStringsSep ":" ([ entry.account ] ++ entry.identifiers);
  factor_client =
    stated_client:
    if stated_client == null then
      null
    else
      {
        inherit (stated_client) identifier servers;
        inherit key_file;
      };
  key_files =
    stated_client:
    let
      lines = map registration_line stated_client.registrations;
      mappings = writeText "yubikey_mappings" ''
        ${concatStringsSep "\n" lines}
      '';
    in
    if stated_client == null then
      [ ]
    else
      [
        {
          path = key_file;
          source = "${mappings}";
        }
      ];
  mode_errors =
    { mode, client }:
    let
      client_mode = mode == "client";
      client_presence = client != null;
      field_arguments = {
        path = [ "client" ];
        structure_name = "yubico";
        variant_name = mode;
      };
    in
    if client_mode && !client_presence then
      [ (error.absence.variant_field field_arguments) ]
    else if !client_mode && client_presence then
      [ (error.excess.variant_field field_arguments) ]
    else
      [ ];
in
adapter {
  port = ports.flavors.security.authentication.methods;
  name = "yubico";
  receivers = [
    ports.flavors.security.authentication.stack
    ports.flavors.base.hierarchy
  ];
  inherit settings;
  implementation =
    {
      node,
      settings,
      ...
    }:
    let
      stated_client = settings.client;
    in
    {
      errors = mode_errors settings;
      contributions = [
        (contribution ports.flavors.security.authentication.stack {
          factors = [
            {
              kind = "yubico_otp";
              module = "${yubico-pam}/lib/security/pam_yubico.so";
              kinds.yubico_otp = {
                inherit (settings) mode;
                client = factor_client stated_client;
              };
              inherit (node) services position;
            }
          ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ yubico-pam ];
          configuration_files = key_files stated_client;
        })
      ];
    };
}
