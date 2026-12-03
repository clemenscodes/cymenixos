{ cymenixos, platform, ... }:
let
  inherit (cymenixos.tree) nodes;
  inherit (builtins)
    elemAt
    filter
    listToAttrs
    match
    storeDir
    ;
  inherit (cymenixos)
    filling
    type
    ;
  glibc = nodes."flavors/region".adapters.glibc;
  region =
    value:
    filling {
      type = glibc.port.settings;
      inherit value;
    };
  settings = filling {
    type = glibc.settings;
    value = { };
  };
  outcome =
    value:
    glibc.implementation {
      node = region value;
      inherit settings;
    };
  contribution = value: elemAt (outcome value).contributions 0;
  variables = value: (contribution value).value.session.variables;
  variable_table = value: listToAttrs (variables value);
  mixed_region = {
    language = "en_US.UTF-8";
    formats.time = "de_DE.UTF-8";
    time_zone = "Europe/Berlin";
  };
  language_region = {
    language = "de_DE.UTF-8";
  };
  mixed_table = variable_table mixed_region;
  language_table = variable_table language_region;
  variable_name = variable: variable.name;
  zone_presence = variable: variable.name == "TZ";
  mixed_contribution = contribution mixed_region;
  zone_pattern = ":${storeDir}/.*-tzdata-.*/share/zoneinfo/Europe/Berlin";
  archive_pattern = "${storeDir}/.*-glibc-locales-.*/lib/locale/locale-archive";
  fixture = import ../../../tests/fixture { inherit cymenixos platform; };
  region_flavor.region = {
    adapter = "glibc";
    language = "en_US.UTF-8";
  };
  german_region.region.language = "de_DE.UTF-8";
  region_instance =
    arguments:
    fixture.instance (
      {
        flavor = region_flavor;
        scope = null;
        key = "region";
      }
      // arguments
    );
  alice_language =
    user:
    (region_instance {
      alice = german_region;
      inherit user;
    }).interface.language.tag;
in
[
  {
    name = "a language that is no locale of glibc is an error, and a locale is none";
    outcome =
      map
        (language: map (entry: entry.variant) (outcome { inherit language; }).errors)
        [
          "de-DE"
          "de_DE.UTF-8"
          "C"
        ];
    expectation = [
      [ "type_mismatch" ]
      [ ]
      [ ]
    ];
  }
  {
    name = "glibc offers the language for every format the region leaves out";
    outcome = (outcome mixed_region).interface;
    expectation = {
      language = {
        locale = "en_US.UTF-8";
        tag = "en-US";
      };
      formats = {
        time = "de_DE.UTF-8";
        numerals = "en_US.UTF-8";
        currency = "en_US.UTF-8";
        measurement = "en_US.UTF-8";
        paper = "en_US.UTF-8";
      };
      time_zone = "Europe/Berlin";
    };
  }
  {
    name = "the interface of glibc conforms to the port of the region";
    outcome = type.errors {
      type = glibc.port.interface;
      value = (outcome language_region).interface;
    };
    expectation = [ ];
  }
  {
    name = "glibc sets every category of the locale";
    outcome = map variable_name (variables language_region);
    expectation = [
      "LANG"
      "LC_ADDRESS"
      "LC_COLLATE"
      "LC_CTYPE"
      "LC_IDENTIFICATION"
      "LC_MESSAGES"
      "LC_NAME"
      "LC_TELEPHONE"
      "LC_MONETARY"
      "LC_MEASUREMENT"
      "LC_NUMERIC"
      "LC_PAPER"
      "LC_TIME"
      "LOCALE_ARCHIVE"
    ];
  }
  {
    name = "the language names the messages, a format its own category";
    outcome = {
      inherit (mixed_table)
        LANG
        LC_MESSAGES
        LC_TIME
        LC_NUMERIC
        ;
    };
    expectation = {
      LANG = "en_US.UTF-8";
      LC_MESSAGES = "en_US.UTF-8";
      LC_TIME = "de_DE.UTF-8";
      LC_NUMERIC = "en_US.UTF-8";
    };
  }
  {
    name = "the time zone names its file in the database of time zones";
    outcome = match zone_pattern mixed_table.TZ != null;
    expectation = true;
  }
  {
    name = "a region without a time zone sets no zone";
    outcome = filter zone_presence (variables language_region);
    expectation = [ ];
  }
  {
    name = "glibc names its archive of locales";
    outcome = match archive_pattern language_table.LOCALE_ARCHIVE != null;
    expectation = true;
  }
  {
    name = "the contribution of glibc conforms to the home of its user";
    outcome = type.errors {
      type = mixed_contribution.receiver.reception.structure;
      inherit (mixed_contribution) value;
    };
    expectation = [ ];
  }
  {
    name = "a machine with glibc as the region of alice and bob assembles";
    outcome = (region_instance { }).errors;
    expectation = [ ];
  }
  {
    name = "the language alice prefers wins, and bob keeps that of the flavor";
    outcome = {
      alice = alice_language "alice";
      bob = alice_language "bob";
    };
    expectation = {
      alice = "de-DE";
      bob = "en-US";
    };
  }
]
