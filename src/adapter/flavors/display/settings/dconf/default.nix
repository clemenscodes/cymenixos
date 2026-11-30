{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages)
    callPackage
    dconf
    lib
    writeText
    ;
  inherit (lib) concatStrings concatStringsSep mapAttrsToList;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  setting_line = key: value: "${key}=${value}\n";
  section =
    path: values:
    "[${path}]\n" + concatStrings (mapAttrsToList setting_line values);
in
adapter {
  port = ports.flavors.display.settings;
  name = "dconf";
  receivers = [ ports.flavors.base.hierarchy ];
  settings = structure "dconf" {
    default_values = field (type.map (type.map type.text)) { default = { }; };
  };
  implementation =
    { settings, ... }:
    let
      sections = mapAttrsToList section settings.default_values;
      keyfile = concatStringsSep "\n" sections;
      database = callPackage ./database { inherit keyfile; };
      profile = writeText "user" ''
        user-db:user
        file-db:${database}
      '';
    in
    {
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = [ dconf ];
          configuration_files = [
            {
              path = "/etc/dconf/profile/user";
              source = "${profile}";
            }
          ];
          session_variables = [
            {
              name = "GIO_EXTRA_MODULES";
              separator = ":";
              value = "${dconf.lib}/lib/gio/modules";
            }
          ];
        })
      ];
    };
}
