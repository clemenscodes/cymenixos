{ cymenixos, ... }:
let
  inherit (cymenixos.packages) glibcLocales lib writeText;
  inherit (lib) concatLines;
  inherit (cymenixos) adapter contribution ports;
  category_names = [
    "LANG"
    "LC_ADDRESS"
    "LC_COLLATE"
    "LC_CTYPE"
    "LC_IDENTIFICATION"
    "LC_MEASUREMENT"
    "LC_MONETARY"
    "LC_NAME"
    "LC_NUMERIC"
    "LC_PAPER"
    "LC_TELEPHONE"
    "LC_TIME"
  ];
  variable_line = variable: "${variable.name}=${variable.value}";
  archive_variable = {
    name = "LOCALE_ARCHIVE";
    value = "/usr/lib/locale/locale-archive";
  };
in
adapter {
  port = ports.flavors.identity.locale;
  name = "glibc";
  receivers = [ ports.flavors.base.hierarchy ];
  implementation =
    { node, ... }:
    let
      variable = name: {
        inherit name;
        value = node.language_tag;
      };
      variables = map variable category_names;
      lines = map variable_line variables;
      configuration = writeText "locale.conf" (concatLines lines);
    in
    {
      interface = {
        inherit (node) language_tag;
        archive = archive_variable.value;
      };
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = [ glibcLocales ];
          session_variables = variables ++ [ archive_variable ];
          configuration_files = [
            {
              path = "/etc/locale.conf";
              source = "${configuration}";
            }
          ];
        })
      ];
    };
}
