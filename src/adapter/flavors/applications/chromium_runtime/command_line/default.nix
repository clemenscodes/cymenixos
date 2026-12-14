{ cymenixos }:
let
  inherit (cymenixos) structure type;
  inherit (structure) field list_field;
  features = structure "chromium features" {
    activations = list_field type.text;
    deactivations = list_field type.text;
  };
in
structure "chromium command line" {
  arguments = list_field type.text;
  features = field features { default = { }; };
}
