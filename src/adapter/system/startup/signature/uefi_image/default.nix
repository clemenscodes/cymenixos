{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    cost
    ports
    structure
    type
    ;
  signer = structure "uefi_image signer" {
    key = structure.field type.text { };
    certificate = structure.field type.text { };
    engine = structure.field (type.option type.text) { default = null; };
  };
in
adapter {
  port = ports.system.startup.signature;
  name = "uefi_image";
  settings = structure "uefi_image" {
    image = structure.field (type.option type.text) {
      default = null;
      cost = cost.installation;
    };
    certificates = structure.list_field type.text;
    signer = structure.field (type.option signer) { default = null; };
  };
  implementation = { settings, ... }: {
    interface = {
      inherit (settings) image certificates signer;
    };
  };
}
