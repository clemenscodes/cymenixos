{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    elemAt
    filter
    map
    parseDrvName
    ;
  adapter = cymenixos.tree.nodes."flavors/identity/locale".adapters.glibc;
  outcome = adapter.implementation { node.language_tag = "de_DE.UTF-8"; };
  hierarchy = (elemAt outcome.contributions 0).value;
  program_name = program: (parseDrvName program.name).name;
  category_values = filter (
    variable: variable.name != "LOCALE_ARCHIVE"
  ) hierarchy.session_variables;
in
[
  {
    name = "the locale contributes to the hierarchy alone";
    outcome = map (
      contribution: concatStringsSep "." contribution.receiver.path
    ) outcome.contributions;
    expectation = [ "flavors.base.hierarchy" ];
  }
  {
    name = "the locale brings the locales of glibc as a program";
    outcome = map program_name hierarchy.programs;
    expectation = [ "glibc-locales" ];
  }
  {
    name = "the locale sets twelve categories to the language tag";
    outcome = {
      count = builtins.length category_values;
      values = map (variable: variable.value) (
        filter (variable: variable.name == "LANG") category_values
      );
    };
    expectation = {
      count = 12;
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
    ) hierarchy.session_variables;
    expectation = [
      {
        name = "LOCALE_ARCHIVE";
        value = "/usr/lib/locale/locale-archive";
      }
    ];
  }
  {
    name = "the locale writes its file below the etc";
    outcome = map (file: file.path) hierarchy.configuration_files;
    expectation = [ "/etc/locale.conf" ];
  }
  {
    name = "the interface of the locale states its language and its archive";
    outcome = outcome.interface;
    expectation = {
      language_tag = "de_DE.UTF-8";
      archive = "/usr/lib/locale/locale-archive";
    };
  }
]
