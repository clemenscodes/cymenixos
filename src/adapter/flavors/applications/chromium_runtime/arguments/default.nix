{ packages }:
{
  desktop,
  arguments ? [ ],
  activations ? [ ],
  deactivations ? [ ],
}:
let
  inherit (builtins) concatStringsSep elem filter;
  inherit (packages.lib) optional unique;
  protocols = {
    wayland = {
      arguments = [
        "--ozone-platform=wayland"
        "--enable-wayland-ime"
      ];
      activations = [ "WaylandWindowDecorations" ];
    };
    x11 = {
      arguments = [ "--ozone-platform=x11" ];
      activations = [ ];
    };
  };
  protocol_absence = {
    arguments = [ ];
    activations = [ ];
  };
  protocol =
    if desktop == null then
      protocol_absence
    else
      protocols.${desktop.display_protocol};
  feature_switch =
    switch_name: feature_names:
    optional (
      feature_names != [ ]
    ) "${switch_name}=${concatStringsSep "," feature_names}";
  deactivation_absence = feature_name: !(elem feature_name deactivations);
  protocol_activations = filter deactivation_absence protocol.activations;
  feature_activations = unique (activations ++ protocol_activations);
  feature_deactivations = unique deactivations;
  activation_switches = feature_switch "--enable-features" feature_activations;
  deactivation_switches = feature_switch "--disable-features" feature_deactivations;
  switches = activation_switches ++ deactivation_switches;
in
arguments ++ protocol.arguments ++ switches
