{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    structure
    type
    ;
  inherit (builtins) listToAttrs;
  inherit (structure) field;
  languages = [ "zsh" ];
  language_field = language: {
    name = language;
    value = field (type.option type.text) { default = null; };
  };
  language_text = structure "shell language text" (
    listToAttrs (map language_field languages)
  );
  language_texts = field language_text { default = { }; };
  initialization = structure "shell initialization" {
    body = language_texts;
    conclusion = language_texts;
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "shell" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
  };
  reception.structure = structure "shell work" {
    aliases = field (type.map type.text) { default = { }; };
    initialization = field initialization { default = { }; };
  };
  interface = structure "shell interface" {
    login_path = field type.text { };
    package = field type.derivation { };
  };
}
