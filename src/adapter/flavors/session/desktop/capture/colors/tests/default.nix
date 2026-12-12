{ cymenixos, ... }:
let
  inherit (cymenixos)
    filling
    type
    ;
  inherit (cymenixos.tree.ports.flavors.session.desktop.capture) colors;
  marker_name = marker: marker.name;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = colors.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a flavor may leave out the pickers of colors";
    outcome = colors.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the adapter of a picker of colors needs an activation";
    outcome = colors.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a picker of colors is a role of an account";
    outcome = map marker_name colors.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a flavor selects its pickers of colors side by side as a list of adapters";
    outcome = {
      cardinality = colors.adapters.name;
      inherit (colors) entry;
    };
    expectation = {
      cardinality = "list";
      entry = null;
    };
  }
  {
    name = "a picker of colors binds no chord, writes hex and copies nothing by default";
    outcome = filling {
      type = colors.settings;
      value = { };
    };
    expectation = {
      chords.picking = null;
      format = "hex";
      clipboard = "clipboard_absence";
    };
  }
  {
    name = "a chord, a format and a copy of a picker of colors conform";
    outcome = errors {
      chords.picking = {
        modifiers = [ "SUPER" ];
        key = "U";
      };
      format = "cmyk";
      clipboard = "clipboard_presence";
    };
    expectation = [ ];
  }
  {
    name = "a format of a color that no picker writes is no setting";
    outcome = errors { format = "lab"; };
    expectation = [ "type_mismatch" ];
  }
]
