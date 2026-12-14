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
  realizations =
    value:
    (dconf.implementation {
      node = { };
      settings = fill value;
    }).interface.realization.root;
  root_work = value: head (realizations value);
  stated_values = {
    default_values = {
      "org/gnome/desktop/interface" = {
        color-scheme = "'prefer-dark'";
      };
      "org/gnome/desktop/sound".event-sounds = "false";
    };
  };
  profile_text = (head (root_work stated_values).configuration_files).source;
in
[
  {
    name = "dconf states no default value unless a configuration does";
    outcome = (fill { }).default_values;
    expectation = { };
  }
  {
    name = "dconf offers the root of the interface linux alone";
    outcome = dconf.realizations;
    expectation = [ "root" ];
  }
  {
    name = "dconf installs itself and loads its modules for GIO";
    outcome = {
      inherit (root_work { }) programs;
      variables = (root_work { }).session_variables;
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
    outcome = (head (root_work { }).configuration_files).path;
    expectation = "/etc/dconf/profile/user";
  }
  {
    name = "the profile without defaults names an empty keyfile";
    outcome = (head (root_work { }).configuration_files).source;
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
