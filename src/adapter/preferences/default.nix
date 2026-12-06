{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    linux
    port
    ports
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (cymenixos.authority) account_marker;
  inherit (linux.structures.generation) configuration_file managed_directory;
  inherit (cymenixos.generation.structures)
    managed_link
    session_variable
    ;
  inherit (cymenixos.process.structures) step;
  inherit (cymenixos.services.structures.work.account.fields) services;
  home_session = structure "home session" {
    variables = list_field session_variable;
    inherit services;
  };
  home_activation = structure "home activation" {
    steps = list_field step;
  };
  home_persistence = structure "home persistence" {
    directories = list_field type.text;
    files = list_field type.text;
  };
in
port {
  adapters = cardinality.multiple "user";
  adapter_cost = cost.activation;
  markers = [ account_marker ];
  admission = {
    port = ports.system.users;
    setting = "accounts";
  };
  binding = {
    port = ports.flavors;
    marker = account_marker;
  };
  reception.structure = structure "home" {
    programs = list_field type.derivation;
    files = list_field configuration_file;
    links = list_field managed_link;
    directories = list_field managed_directory;
    session = field home_session { default = { }; };
    activation = field home_activation { default = { }; };
    persistence = field home_persistence { default = { }; };
  };
}
