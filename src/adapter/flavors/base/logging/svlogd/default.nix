{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos)
    adapter
    ports
    process
    structure
    type
    ;
  inherit (cymenixos.packages)
    coreutils
    lib
    runit
    writeShellApplication
    ;
  inherit (lib) optional;
  timestamp_options = {
    tai64n = [ "-t" ];
    readable_text = [ "-tt" ];
    iso_8601_text = [ "-ttt" ];
  };
  timestamp_type = type.enumeration [
    "tai64n"
    "readable_text"
    "iso_8601_text"
  ];
  configuration_lines =
    rotation:
    optional (rotation.size != null) "s${toString rotation.size.bytes}"
    ++ optional (rotation.count != null) "n${toString rotation.count}";
  configuration_text =
    lines:
    if lines == [ ] then
      ''
        rm --force "$log_directory/config"
      ''
    else
      ''
        printf '%s\n' ${concatStringsSep " " lines} > "$log_directory/config"
      '';
  recorder_program =
    options: lines:
    writeShellApplication {
      name = "log-recorder";
      runtimeInputs = [
        coreutils
        runit
      ];
      text = ''
        log_directory="$1"
        ${configuration_text lines}exec svlogd ${concatStringsSep " " options} "$log_directory"
      '';
    };
in
adapter {
  port = ports.flavors.base.logging;
  name = "svlogd";
  kernel_interfaces = [ "linux" ];
  realizations = [ "logging" ];
  settings = structure "svlogd" {
    timestamps = structure.field (type.option timestamp_type) { default = null; };
    directory = structure.field type.text { default = "/var/log"; };
  };
  implementation =
    { node, settings, ... }:
    let
      options =
        if settings.timestamps == null then
          [ ]
        else
          timestamp_options.${settings.timestamps};
      lines = configuration_lines node.rotation;
      program = recorder_program options lines;
    in
    {
      interface = {
        recorder = process.invocation "${program}/bin/log-recorder" [ ];
        realization.logging = [ { inherit (settings) directory; } ];
      };
    };
}
