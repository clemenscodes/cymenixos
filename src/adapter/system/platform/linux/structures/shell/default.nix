{ core }:
let
  inherit (builtins) listToAttrs;
  inherit (core.module_system) structure type;
  inherit (structure) field;
  languages = [
    "posix_shell"
    "bourne_again_shell"
    "z_shell"
    "friendly_interactive_shell"
  ];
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
{
  inherit languages initialization;
}
