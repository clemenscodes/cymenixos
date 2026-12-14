{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos.packages)
    lib
    pam_u2f
    writeText
    ;
  inherit (lib) optional;
  inherit (cymenixos)
    adapter
    ports
    structure
    type
    ;
  inherit (structure) field;
  authentication_file = "/etc/u2f_keys";
  registration_structure = structure "u2f registration" {
    account = field type.text { };
    mappings = field (type.list type.text) { };
  };
  verification_requirement = field (type.option type.boolean) { default = null; };
  unregistered_account = structure "u2f unregistered account" {
    passage = field type.boolean { default = false; };
  };
  verification = structure "u2f verification" {
    pin = verification_requirement;
    user = verification_requirement;
  };
  registration_line =
    registration:
    concatStringsSep ":" ([ registration.account ] ++ registration.mappings);
  verification_arguments =
    name: requirement:
    optional (requirement != null) "${name}=${if requirement then "1" else "0"}";
  module_arguments =
    settings:
    let
      inherit (settings) origin;
      origin_arguments = optional (origin != null) "origin=${origin}";
      account_passage = settings.unregistered_account.passage;
      passage_arguments = optional account_passage "nouserok";
    in
    [ "authfile=${authentication_file}" ]
    ++ optional settings.cue "cue"
    ++ verification_arguments "pinverification" settings.verification.pin
    ++ verification_arguments "userverification" settings.verification.user
    ++ origin_arguments
    ++ passage_arguments;
in
adapter {
  port = ports.flavors.security.authentication.methods;
  name = "u2f";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "authentication"
    "root"
  ];
  required_realizations = [
    "authentication"
    "root"
  ];
  settings = structure "u2f" {
    cue = field type.boolean { default = false; };
    verification = field verification { default = { }; };
    origin = field (type.option type.text) { default = null; };
    unregistered_account = field unregistered_account { default = { }; };
    registrations = field (type.list registration_structure) { };
  };
  implementation =
    {
      node,
      settings,
      ...
    }:
    let
      authentication_keys = writeText "u2f_keys" ''
        ${concatStringsSep "\n" (map registration_line settings.registrations)}
      '';
    in
    {
      interface.realization = {
        authentication = [
          {
            factors = [
              {
                inherit (node) purposes;
                modules.pam = {
                  path = "${pam_u2f}/lib/security/pam_u2f.so";
                  arguments = module_arguments settings;
                };
              }
            ];
          }
        ];
        root = [
          {
            programs = [ pam_u2f ];
            configuration_files = [
              {
                path = authentication_file;
                source = "${authentication_keys}";
              }
            ];
          }
        ];
      };
    };
}
