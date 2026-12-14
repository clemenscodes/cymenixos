{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    filter
    head
    listToAttrs
    map
    parseDrvName
    removeAttrs
    ;
  adapter = cymenixos.tree.nodes."flavors/identity/locale".adapters.glibc;
  node =
    value:
    cymenixos.filling {
      type = adapter.port.settings;
      inherit value;
    };
  yielded = value: adapter.implementation { node = node value; };
  outcome = yielded { language_tag = "de_DE.UTF-8"; };
  english_outcome = yielded {
    language_tag = "en_US.UTF-8";
    formats = {
      time = "de_DE.UTF-8";
      collation = "de_DE.UTF-8";
    };
  };
  english_table = listToAttrs (head english_outcome.interface.realization.root)
    .session_variables;
  interface_paper = value: (yielded value).interface.paper;
  root_work = head outcome.interface.realization.root;
  program_name = program: (parseDrvName program.name).name;
  category_values = filter (
    variable: variable.name != "LOCALE_ARCHIVE"
  ) root_work.session_variables;
in
[
  {
    name = "the locale offers its realization in the channels locale and root";
    outcome = attrNames outcome.interface.realization;
    expectation = [
      "locale"
      "root"
    ];
  }
  {
    name = "the locale brings the locales of glibc as a program";
    outcome = map program_name root_work.programs;
    expectation = [ "glibc-locales" ];
  }
  {
    name = "the locale sets LANG and every one of the twelve categories to the language tag";
    outcome = {
      count = builtins.length category_values;
      values = map (variable: variable.value) (
        filter (variable: variable.name == "LANG") category_values
      );
    };
    expectation = {
      count = 13;
      values = [ "de_DE.UTF-8" ];
    };
  }
  {
    name = "every category of the locale has the language tag";
    outcome =
      map (variable: variable.value) category_values
      == map (_: "de_DE.UTF-8") category_values;
    expectation = true;
  }
  {
    name = "the locale names its archive below the lib of the flavor";
    outcome = filter (
      variable: variable.name == "LOCALE_ARCHIVE"
    ) root_work.session_variables;
    expectation = [
      {
        name = "LOCALE_ARCHIVE";
        value = "/usr/lib/locale/locale-archive";
      }
    ];
  }
  {
    name = "the locale writes its file below the etc";
    outcome = map (file: file.path) root_work.configuration_files;
    expectation = [ "/etc/locale.conf" ];
  }
  {
    name =
      "the interface of the locale states its language and its paper, and Linux its variables"
      + " in the channel locale";
    outcome =
      removeAttrs outcome.interface [
        "formats"
        "realization"
      ]
      // {
        archive =
          (builtins.elemAt outcome.interface.realization.locale.session_variables 13)
          .value;
      };
    expectation = {
      language_tag = "de_DE.UTF-8";
      paper = "a4";
      archive = "/usr/lib/locale/locale-archive";
    };
  }
  {
    name = "the interface of the locale names a locale for every format";
    outcome = english_outcome.interface.formats;
    expectation = {
      time = "de_DE.UTF-8";
      numerals = "en_US.UTF-8";
      currency = "en_US.UTF-8";
      measurement = "en_US.UTF-8";
      paper = "en_US.UTF-8";
      collation = "de_DE.UTF-8";
      address = "en_US.UTF-8";
      telephone = "en_US.UTF-8";
      names = "en_US.UTF-8";
    };
  }
  {
    name = "the paper follows the territory of the format paper";
    outcome = map interface_paper [
      { language_tag = "en_US.UTF-8"; }
      { language_tag = "es_MX.UTF-8"; }
      { language_tag = "de_DE.UTF-8"; }
      { language_tag = "C.UTF-8"; }
      {
        language_tag = "de_DE.UTF-8";
        formats.paper = "en_CA.UTF-8";
      }
    ];
    expectation = [
      "letter"
      "letter"
      "a4"
      "a4"
      "letter"
    ];
  }
  {
    name = "the interface of the locale conforms to its port";
    outcome = cymenixos.type.errors {
      type = adapter.port.interface;
      value = removeAttrs english_outcome.interface [ "realization" ];
    };
    expectation = [ ];
  }
  {
    name = "a format of the locale names its own category, the rest the language tag";
    outcome = {
      inherit (english_table)
        LANG
        LC_MESSAGES
        LC_TIME
        LC_COLLATE
        LC_NUMERIC
        ;
    };
    expectation = {
      LANG = "en_US.UTF-8";
      LC_MESSAGES = "en_US.UTF-8";
      LC_TIME = "de_DE.UTF-8";
      LC_COLLATE = "de_DE.UTF-8";
      LC_NUMERIC = "en_US.UTF-8";
    };
  }
]
