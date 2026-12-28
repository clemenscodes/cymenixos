{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (cymenixos.tree) nodes;
  inherit (builtins)
    elemAt
    filter
    listToAttrs
    match
    removeAttrs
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
  machine_dependencies = {
    locale = null;
    time_zone = null;
  };
  machine_outcome =
    dependencies: value:
    glibc.implementation {
      node = region value;
      inherit settings dependencies;
    };
  outcome = machine_outcome machine_dependencies;
  locale_node = {
    language_tag = "en_US.UTF-8";
    formats.time = "de_DE.UTF-8";
  };
  locale_interface =
    (locale_glibc.implementation { node = locale_settings; }).interface;
  locale_glibc = nodes."flavors/identity/locale".adapters.glibc;
  locale_settings = filling {
    type = locale_glibc.port.settings;
    value = locale_node;
  };
  machine_region = machine_outcome {
    locale = locale_interface;
    time_zone.name = "Europe/Berlin";
  };
  machine_variables =
    value:
    (elemAt (machine_region value).interface.realization.home 0).session.variables;
  machine_table = value: listToAttrs (machine_variables value);
  clock_region = {
    language = "de_DE.UTF-8";
    clock = {
      hour_cycle = "twenty_four_hour_cycle";
      patterns = {
        date = "%d.%m.%Y";
        time = "%H:%M";
      };
    };
  };
  home_value = value: elemAt (outcome value).interface.realization.home 0;
  port_interface = result: removeAttrs result.interface [ "realization" ];
  variables = value: (home_value value).session.variables;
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
  fallback_region = {
    language = "de_DE.UTF-8";
    fallback_languages = [
      "en_US"
      "fr_FR"
    ];
  };
  fallback_table = variable_table fallback_region;
  separate_region = {
    language = "en_US.UTF-8";
    formats = {
      collation = "de_DE.UTF-8";
      address = "de_DE.UTF-8";
      telephone = "de_DE.UTF-8";
      names = "de_DE.UTF-8";
    };
  };
  separate_table = variable_table separate_region;
  variable_name = variable: variable.name;
  zone_presence = variable: variable.name == "TZ";
  mixed_offer = home_value mixed_region;
  zone_pattern = ":${storeDir}/.*-tzdata-.*/share/zoneinfo/Europe/Berlin";
  archive_pattern = "${storeDir}/.*-glibc-locales-.*/lib/locale/locale-archive";
  region_flavor.region = {
    adapter = "glibc";
    language = "en_US.UTF-8";
  };
  machine_flavor = {
    region.adapter = "glibc";
    identity = {
      locale = {
        adapter = "glibc";
        language_tag = "de_DE.UTF-8";
      };
      time_zone = {
        adapter = "tzdata";
        name = "Europe/Berlin";
      };
    };
  };
  machine_instance = region_instance { flavor = machine_flavor; };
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
    outcome = port_interface (outcome mixed_region);
    expectation = {
      language = {
        locale = "en_US.UTF-8";
        tag = "en-US";
        code = "en";
      };
      formats = {
        time = "de_DE.UTF-8";
        numerals = "en_US.UTF-8";
        currency = "en_US.UTF-8";
        measurement = "en_US.UTF-8";
        paper = "en_US.UTF-8";
        collation = "en_US.UTF-8";
        address = "en_US.UTF-8";
        telephone = "en_US.UTF-8";
        names = "en_US.UTF-8";
      };
      fallback_languages = [ ];
      time_zone = "Europe/Berlin";
      clock = {
        hour_cycle = null;
        patterns = {
          date = null;
          time = null;
        };
      };
    };
  }
  {
    name = "the interface of glibc conforms to the port of the region";
    outcome = type.errors {
      type = glibc.port.interface;
      value = port_interface (outcome language_region);
    };
    expectation = [ ];
  }
  {
    name = "glibc sets every category of the locale";
    outcome = map variable_name (variables language_region);
    expectation = [
      "LANG"
      "LC_CTYPE"
      "LC_IDENTIFICATION"
      "LC_MESSAGES"
      "LC_ADDRESS"
      "LC_COLLATE"
      "LC_MONETARY"
      "LC_MEASUREMENT"
      "LC_NAME"
      "LC_NUMERIC"
      "LC_PAPER"
      "LC_TELEPHONE"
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
    name = "the offer of glibc conforms to the home of its user";
    outcome = type.errors {
      type = cymenixos.linux.structures.channels.home;
      value = mixed_offer;
    };
    expectation = [ ];
  }
  {
    name = "a machine with glibc as the region of alice and bob assembles";
    outcome = (region_instance { }).errors;
    expectation = [ ];
  }
  {
    name = "the language alice prefers wins, and bob retains that of the flavor";
    outcome = {
      alice = alice_language "alice";
      bob = alice_language "bob";
    };
    expectation = {
      alice = "de-DE";
      bob = "en-US";
    };
  }
  {
    name = "the collation, the address, the telephone and the names follow their formats";
    outcome = {
      inherit (separate_table)
        LC_MESSAGES
        LC_COLLATE
        LC_ADDRESS
        LC_TELEPHONE
        LC_NAME
        ;
    };
    expectation = {
      LC_MESSAGES = "en_US.UTF-8";
      LC_COLLATE = "de_DE.UTF-8";
      LC_ADDRESS = "de_DE.UTF-8";
      LC_TELEPHONE = "de_DE.UTF-8";
      LC_NAME = "de_DE.UTF-8";
    };
  }
  {
    name = "a region without fallback languages sets no LANGUAGE";
    outcome = language_table ? LANGUAGE;
    expectation = false;
  }
  {
    name = "the fallback languages follow the language in LANGUAGE";
    outcome = fallback_table.LANGUAGE;
    expectation = "de_DE:en_US:fr_FR";
  }
  {
    name = "a region without a language takes the language and the formats of the machine";
    outcome = {
      inherit ((machine_region { }).interface) language;
      inherit ((machine_region { }).interface.formats) time numerals;
      inherit (machine_table { }) LANG LC_TIME LC_NUMERIC;
    };
    expectation = {
      language = {
        locale = "en_US.UTF-8";
        tag = "en-US";
        code = "en";
      };
      time = "de_DE.UTF-8";
      numerals = "en_US.UTF-8";
      LANG = "en_US.UTF-8";
      LC_TIME = "de_DE.UTF-8";
      LC_NUMERIC = "en_US.UTF-8";
    };
  }
  {
    name = "a stated language wins over the locale of the machine, with all its formats";
    outcome = {
      inherit ((machine_region language_region).interface.formats) time;
      inherit ((machine_region language_region).interface.language) locale;
    };
    expectation = {
      time = "de_DE.UTF-8";
      locale = "de_DE.UTF-8";
    };
  }
  {
    name = "a region without a language on a machine without a locale is an error";
    outcome = map (entry: entry.variant) (outcome { }).errors;
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a region without a time zone offers that of the machine and names it in TZ";
    outcome = {
      inherit ((machine_region language_region).interface) time_zone;
      zone = match zone_pattern (machine_table language_region).TZ != null;
    };
    expectation = {
      time_zone = "Europe/Berlin";
      zone = true;
    };
  }
  {
    name = "a region without a time zone on a machine without a zone offers none";
    outcome = (outcome language_region).interface.time_zone;
    expectation = null;
  }
  {
    name = "the clock of the region reaches its interface";
    outcome = (outcome clock_region).interface.clock;
    expectation = clock_region.clock;
  }
  {
    name = "the fallback languages reach the interface in their order";
    outcome = (outcome fallback_region).interface.fallback_languages;
    expectation = [
      "en_US"
      "fr_FR"
    ];
  }
  {
    name = "the interface of glibc with a clock and fallback languages conforms to the port";
    outcome = type.errors {
      type = glibc.port.interface;
      value = port_interface (
        outcome (clock_region // { inherit (fallback_region) fallback_languages; })
      );
    };
    expectation = [ ];
  }
  {
    name = "a machine whose region states nothing reads the locale and the zone of the machine";
    outcome = {
      inherit (machine_instance) errors;
      inherit (machine_instance.interface) time_zone;
      inherit (machine_instance.interface.language) tag;
    };
    expectation = {
      errors = [ ];
      time_zone = "Europe/Berlin";
      tag = "de-DE";
    };
  }
]
