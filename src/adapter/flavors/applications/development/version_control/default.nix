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
  inherit (structure) field list_field option_field;
  inherit (ports.flavors.applications.development.version_control) forges;
  author = structure "author" {
    name = field type.text { };
    mail_address = field type.text { };
  };
  signature_subjects = type.enumeration [
    "commit"
    "tag"
  ];
  signature = structure "signature" {
    key = field type.text { };
    subjects = list_field signature_subjects;
  };
  branches = structure "version control branches" {
    default = option_field type.text;
  };
  pulling = structure "version control pulling" {
    strategy = option_field (
      type.enumeration [
        "merge"
        "rebase"
        "fast_forward"
      ]
    );
  };
  pushing = structure "version control pushing" {
    target = option_field (
      type.enumeration [
        "current"
        "upstream"
        "simple"
        "matching"
        "nothing"
      ]
    );
    upstream = option_field (
      type.enumeration [
        "automatic"
        "manual"
      ]
    );
  };
  whitespace = structure "version control whitespace" {
    errors = list_field (
      type.enumeration [
        "trailing_space"
        "space_before_tab"
        "indent_with_non_tab"
        "tab_in_indent"
        "blank_at_eol"
        "blank_at_eof"
        "cr_at_eol"
      ]
    );
  };
  line_ending = structure "version control line ending" {
    conversion = option_field (
      type.enumeration [
        "input"
        "input_and_output"
        "none"
      ]
    );
  };
  text = structure "version control text" {
    whitespace = field whitespace { default = { }; };
    line_ending = field line_ending { default = { }; };
  };
  credentials = structure "version control credentials" {
    store = option_field (
      type.enumeration [
        "libsecret"
        "none"
      ]
    );
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    forges = type.map (type.adapter forges);
  };
  settings = structure "version control" {
    author = field (type.option author) { default = null; };
    signature = field (type.option signature) { default = null; };
    branches = field branches { default = { }; };
    pulling = field pulling { default = { }; };
    pushing = field pushing { default = { }; };
    text = field text { default = { }; };
    credentials = field credentials { default = { }; };
  };
}
