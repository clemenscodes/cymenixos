{ cymenixos, ... }:
let
  inherit (cymenixos.packages) glibcLocales lib writeText;
  inherit (builtins) elem head match;
  inherit (lib)
    concatLines
    defaultTo
    mapAttrs
    mapAttrsToList
    ;
  inherit (cymenixos) adapter ports;
  language_categories = [
    "LANG"
    "LC_CTYPE"
    "LC_IDENTIFICATION"
    "LC_MESSAGES"
  ];
  format_categories = {
    time = "LC_TIME";
    numerals = "LC_NUMERIC";
    currency = "LC_MONETARY";
    measurement = "LC_MEASUREMENT";
    paper = "LC_PAPER";
    collation = "LC_COLLATE";
    address = "LC_ADDRESS";
    telephone = "LC_TELEPHONE";
    names = "LC_NAME";
  };
  letter_territories = [
    "BZ"
    "CA"
    "CL"
    "CO"
    "CR"
    "GT"
    "MX"
    "NI"
    "PA"
    "PH"
    "PR"
    "SV"
    "US"
    "VE"
  ];
  territory_pattern = "[a-z]{2,3}_([A-Z]{2}).*";
  paper_medium =
    locale:
    let
      territory_match = match territory_pattern locale;
      letter_presence =
        territory_match != null && elem (head territory_match) letter_territories;
    in
    if letter_presence then "letter" else "a4";
  variable_line = variable: "${variable.name}=${variable.value}";
  archive_variable = {
    name = "LOCALE_ARCHIVE";
    value = "/usr/lib/locale/locale-archive";
  };
in
adapter {
  port = ports.flavors.identity.locale;
  name = "glibc";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "locale"
    "root"
  ];
  required_realizations = [ "root" ];
  implementation =
    { node, ... }:
    let
      inherit (node) language_tag;
      format_locale = _: defaultTo language_tag;
      formats = mapAttrs format_locale node.formats;
      language_variable = name: {
        inherit name;
        value = language_tag;
      };
      format_variable = format_name: name: {
        inherit name;
        value = formats.${format_name};
      };
      variables =
        map language_variable language_categories
        ++ mapAttrsToList format_variable format_categories;
      lines = map variable_line variables;
      configuration = writeText "locale.conf" (concatLines lines);
      session_variables = variables ++ [ archive_variable ];
    in
    {
      interface = {
        inherit language_tag formats;
        paper = paper_medium formats.paper;
      };
      interface.realization = {
        locale = { inherit session_variables; };
        root = [
          {
            programs = [ glibcLocales ];
            inherit session_variables;
            configuration_files = [
              {
                path = "/etc/locale.conf";
                source = "${configuration}";
              }
            ];
          }
        ];
      };
    };
}
