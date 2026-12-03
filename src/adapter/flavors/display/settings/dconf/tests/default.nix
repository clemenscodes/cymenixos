{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    head
    ;
  inherit (cymenixos)
    filling
    type
    ;
  lib = {
    concatStrings = concatStringsSep "";
    inherit concatStringsSep;
    mapAttrsToList =
      transformation: attributes:
      map (name: transformation name attributes.${name}) (attrNames attributes);
  };
  packages = {
    inherit lib;
    callPackage = _: arguments: arguments.keyfile;
    dconf = {
      outPath = "/dconf";
      lib = "/dconf-lib";
    };
    writeText = _: text: text;
  };
  dconf = import ../. {
    cymenixos = cymenixos // {
      inherit packages;
    };
  };
  fill =
    value:
    filling {
      type = dconf.settings;
      inherit value;
    };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = dconf.settings;
        inherit value;
      }
    );
  contributions =
    value:
    (dconf.implementation {
      node = { };
      settings = fill value;
    }).contributions;
  hierarchy = value: (head (contributions value)).value;
  stated_values = {
    default_values = {
      "org/gnome/desktop/interface" = {
        color-scheme = "'prefer-dark'";
      };
      "org/gnome/desktop/sound".event-sounds = "false";
    };
  };
  profile_text = (head (hierarchy stated_values).configuration_files).source;
in
[
  {
    name = "dconf states no default value unless a configuration does";
    outcome = (fill { }).default_values;
    expectation = { };
  }
  {
    name = "dconf contributes to the hierarchy of the base alone";
    outcome = map (contribution: contribution.receiver.key) (contributions { });
    expectation = [ "flavors.(flavor).base.hierarchy" ];
  }
  {
    name = "dconf installs itself and loads its modules for GIO";
    outcome = {
      inherit (hierarchy { }) programs;
      variables = (hierarchy { }).session_variables;
    };
    expectation = {
      programs = [
        {
          outPath = "/dconf";
          lib = "/dconf-lib";
        }
      ];
      variables = [
        {
          name = "GIO_EXTRA_MODULES";
          separator = ":";
          value = "/dconf-lib/lib/gio/modules";
        }
      ];
    };
  }
  {
    name = "the profile of dconf is the file user of its directory";
    outcome = (head (hierarchy { }).configuration_files).path;
    expectation = "/etc/dconf/profile/user";
  }
  {
    name = "the profile without defaults names an empty keyfile";
    outcome = (head (hierarchy { }).configuration_files).source;
    expectation = "user-db:user\nfile-db:\n";
  }
  {
    name = "the keyfile of the defaults has a section for every path";
    outcome = profile_text;
    expectation = ''
      user-db:user
      file-db:[org/gnome/desktop/interface]
      color-scheme='prefer-dark'

      [org/gnome/desktop/sound]
      event-sounds=false

    '';
  }
  {
    name = "a default value that is no text is a mismatch";
    outcome = errors { default_values."org/gnome".scheme = 1; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a default value of a section that is no map is a mismatch";
    outcome = errors { default_values."org/gnome" = "dark"; };
    expectation = [ "type_mismatch" ];
  }
]
