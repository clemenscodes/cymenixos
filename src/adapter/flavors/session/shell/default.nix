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
  history_scopes = type.enumeration [
    "session"
    "account"
  ];
  history_exclusions = type.enumeration [
    "consecutive_duplicate"
    "space_prefix"
  ];
  history = structure "shell history" {
    size = field (type.option type.integer) { default = null; };
    scope = field history_scopes { default = "session"; };
    exclusions = field (type.list history_exclusions) { default = [ ]; };
  };
  key_maps = type.enumeration [
    "emacs"
    "vi"
  ];
  line_editor = structure "shell line editor" {
    key_map = field (type.option key_maps) { default = null; };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "shell" {
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
    history = field history { default = { }; };
    line_editor = field line_editor { default = { }; };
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
