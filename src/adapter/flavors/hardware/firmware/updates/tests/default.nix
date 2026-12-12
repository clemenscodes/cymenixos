{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  updates = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) updates.markers;
  filled_settings =
    value:
    filling {
      type = updates.settings;
      inherit value;
    };
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = updates.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the updates of firmware cost an activation to change";
    outcome = updates.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the updates of firmware are an option a flavor may leave out";
    outcome = updates.presence.name;
    expectation = "option";
  }
  {
    name = "the updates of firmware belong to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the updates of firmware are one concept and have no entries";
    outcome = updates.entry;
    expectation = null;
  }
  {
    name = "the catalog offers the stable releases and refreshes every hour by default";
    outcome = (filled_settings { }).catalog;
    expectation = {
      stage = "stable_release";
      refresh = {
        hour = null;
        minute = 0;
        delay_bound.milliseconds = 3600000;
      };
    };
  }
  {
    name = "a catalog that offers the testing releases conforms";
    outcome = setting_variants { catalog.stage = "testing_release"; };
    expectation = [ ];
  }
  {
    name = "a stage beside the stable and the testing release is refused";
    outcome = setting_variants { catalog.stage = "embargo"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a catalog that is a text is refused";
    outcome = setting_variants { catalog = "lvfs"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting of the catalog that the port does not declare is refused";
    outcome = setting_variants { catalog.unknown = true; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a setting that the port does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
]
