{ cymenixos, ... }:
let
  inherit (builtins) attrNames concatStringsSep;
  inherit (cymenixos.packages)
    lib
    writeText
    yubico-pam
    ;
  inherit (lib) optional optionals;
  inherit (cymenixos)
    adapter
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
  modes = {
    client = "client";
    challenge_response = "challenge-response";
  };
  settings = structure "yubico" {
    mode = field (type.enumeration (attrNames modes)) { default = "client"; };
    client = field (type.option client) { default = null; };
  };
  registration_line =
    entry: concatStringsSep ":" ([ entry.account ] ++ entry.identifiers);
  client_arguments =
    stated_client:
    let
      inherit (stated_client) servers;
      server_list = concatStringsSep ";" servers;
      server_arguments = optional (servers != [ ]) "urllist=${server_list}";
    in
    [
      "id=${stated_client.identifier}"
      "authfile=${key_file}"
    ]
    ++ server_arguments;
  module_arguments =
    { mode, client }:
    let
      stated_arguments = optionals (client != null) (client_arguments client);
    in
    [ "mode=${modes.${mode}}" ] ++ stated_arguments;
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
  kernel_interfaces = [ "linux" ];
  realizations = [
    "authentication"
    "root"
  ];
  required_realizations = [
    "authentication"
    "root"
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
      interface.realization = {
        authentication = [
          {
            factors = [
              {
                inherit (node) purposes;
                modules.pam = {
                  path = "${yubico-pam}/lib/security/pam_yubico.so";
                  arguments = module_arguments settings;
                };
              }
            ];
          }
        ];
        root = [
          {
            programs = [ yubico-pam ];
            configuration_files = key_files stated_client;
          }
        ];
      };
    };
}
