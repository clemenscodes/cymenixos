{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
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
      dependencies,
      ...
    }:
    let
      inherit (node) fallback_languages clock;
      inherit (settings) locale_archive zone_database;
      inherit (dependencies) locale;
      machine_zone = dependencies.time_zone;
      machine_language = if locale == null then null else locale.language_tag;
      language = defaultTo machine_language node.language;
      language_format =
        format_name:
        if node.language == null && locale != null then
          locale.formats.${format_name}
        else
          language;
      format_locale = format_name: defaultTo (language_format format_name);
      formats = mapAttrs format_locale node.formats;
      machine_zone_name = if machine_zone == null then null else machine_zone.name;
      time_zone = defaultTo machine_zone_name node.time_zone;
      language_variable = name: nameValuePair name language;
      format_variable =
        format_name: category: nameValuePair category formats.${format_name};
      language_variables = map language_variable language_categories;
      format_variables = mapAttrsToList format_variable format_categories;
      zone_path = zone: ":${zone_database}/share/zoneinfo/${zone}";
      zone_variable = zone: nameValuePair "TZ" (zone_path zone);
      zone_variables = optional (time_zone != null) (zone_variable time_zone);
      fallback_text = concatStringsSep ":" ([ locale_name ] ++ fallback_languages);
      fallback_variables = optional (fallback_languages != [ ]) (
        nameValuePair "LANGUAGE" fallback_text
      );
      archive_path = "${locale_archive}/lib/locale/locale-archive";
      archive_variable = nameValuePair "LOCALE_ARCHIVE" archive_path;
      locale_name = head (split "[.@]" language);
      language_interface = {
        locale = language;
        tag = replaceStrings [ "_" ] [ "-" ] locale_name;
        code = head (split "_" locale_name);
      };
      variables =
        language_variables
        ++ format_variables
        ++ fallback_variables
        ++ zone_variables
        ++ [ archive_variable ];
      locale_pattern = "C([.]UTF-8)?|POSIX|[a-z]{2,3}(_[A-Z]{2})?([.][A-Za-z0-9-]+)?(@[a-z]+)?";
      language_error = error.mismatch.type {
        path = [ "language" ];
        expectation = "a locale of glibc, such as de_DE.UTF-8";
        finding = language;
      };
      absence_error = error.mismatch.type {
        path = [ "language" ];
        expectation = "a language, or a node of flavors.identity.locale";
        finding = "no language and no locale of the machine";
      };
      errors =
        if language == null then
          [ absence_error ]
        else
          optional (match locale_pattern language == null) language_error;
    in
    {
      inherit errors;
      interface = {
        language = language_interface;
        inherit
          formats
          fallback_languages
          time_zone
          clock
          ;
      };
      contributions = [
        (contribution preferences {
          session = { inherit variables; };
        })
      ];
    };
}
