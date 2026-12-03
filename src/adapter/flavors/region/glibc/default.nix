{ cymenixos, ... }:
let
  inherit (builtins)
    head
    mapAttrs
    match
    replaceStrings
    split
    ;
  inherit (packages) glibcLocales lib tzdata;
  inherit (lib)
    defaultTo
    mapAttrsToList
    nameValuePair
    optional
    ;
  inherit (cymenixos)
    adapter
    contribution
    error
    packages
    ports
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports) preferences;
  language_categories = [
    "LANG"
    "LC_ADDRESS"
    "LC_COLLATE"
    "LC_CTYPE"
    "LC_IDENTIFICATION"
    "LC_MESSAGES"
    "LC_NAME"
    "LC_TELEPHONE"
  ];
  format_categories = {
    time = "LC_TIME";
    numerals = "LC_NUMERIC";
    currency = "LC_MONETARY";
    measurement = "LC_MEASUREMENT";
    paper = "LC_PAPER";
  };
in
adapter {
  port = ports.flavors.region;
  name = "glibc";
  receivers = [ preferences ];
  settings = structure "glibc" {
    locale_archive = field type.derivation { default = glibcLocales; };
    zone_database = field type.derivation { default = tzdata; };
  };
  implementation =
    {
      node,
      settings,
      ...
    }:
    let
      inherit (node) language time_zone;
      inherit (settings) locale_archive zone_database;
      format_locale = _: defaultTo language;
      formats = mapAttrs format_locale node.formats;
      language_variable = name: nameValuePair name language;
      format_variable =
        format_name: category: nameValuePair category formats.${format_name};
      language_variables = map language_variable language_categories;
      format_variables = mapAttrsToList format_variable format_categories;
      zone_path = zone: ":${zone_database}/share/zoneinfo/${zone}";
      zone_variable = zone: nameValuePair "TZ" (zone_path zone);
      zone_variables = optional (time_zone != null) (zone_variable time_zone);
      archive_path = "${locale_archive}/lib/locale/locale-archive";
      archive_variable = nameValuePair "LOCALE_ARCHIVE" archive_path;
      locale_name = head (split "[.@]" language);
      language_interface = {
        locale = language;
        tag = replaceStrings [ "_" ] [ "-" ] locale_name;
      };
      variables =
        language_variables
        ++ format_variables
        ++ zone_variables
        ++ [ archive_variable ];
      locale_pattern = "C([.]UTF-8)?|POSIX|[a-z]{2,3}(_[A-Z]{2})?([.][A-Za-z0-9-]+)?(@[a-z]+)?";
      language_error = error.mismatch.type {
        path = [ "language" ];
        expectation = "a locale of glibc, such as de_DE.UTF-8";
        finding = language;
      };
      errors = optional (match locale_pattern language == null) language_error;
    in
    {
      inherit errors;
      interface = {
        language = language_interface;
        inherit formats time_zone;
      };
      contributions = [
        (contribution preferences {
          session = { inherit variables; };
        })
      ];
    };
}
