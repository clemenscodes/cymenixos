{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field option_field;
  inherit (cymenixos.process.structures) duration;
  services = type.enumeration [ "google_drive" ];
  directions = type.enumeration [
    "download"
    "upload"
  ];
  file_name_encryptions = type.enumeration [
    "standard"
    "obfuscation"
    "absence"
  ];
  directory_name_encryptions = type.enumeration [
    "presence"
    "absence"
  ];
  mount = structure "remote storage mount" {
    location = field type.text { };
    alias = option_field type.text;
  };
  synchronization = structure "remote storage synchronization" {
    location = field type.text { };
    interval = field duration { };
    direction = field directions { };
    alias = option_field type.text;
  };
  encryption = structure "remote storage encryption" {
    file_names = field file_name_encryptions { default = "standard"; };
    directory_names = field directory_name_encryptions {
      default = "presence";
    };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  settings = structure "remote storage" {
    name = field type.text { };
    service = field services { };
    mount = option_field mount;
    synchronization = option_field synchronization;
    encryption = option_field encryption;
  };
}
