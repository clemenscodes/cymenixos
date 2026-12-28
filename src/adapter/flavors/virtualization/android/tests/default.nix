{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.ports.flavors) identity;
  android = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) android.markers;
  filled =
    value:
    filling {
      type = android.settings;
      inherit value;
    };
  error_location = settings_error: {
    inherit (settings_error) variant path;
  };
  error_locations =
    value:
    map error_location (
      type.errors {
        type = android.settings;
        inherit value;
      }
    );
in
[
  {
    name = "android reads the locale and the time zone of the machine";
    outcome =
      android.dependencies == {
        locale = type.option (type.adapter identity.locale);
        time_zone = type.option (type.adapter identity.time_zone);
      };
    expectation = true;
  }
  {
    name = "android states no exception of the locale or the time zone by default";
    outcome =
      let
        inherit (filled { }) region;
      in
      {
        locale = region.locale.language_tag;
        time_zone = region.time_zone.name;
      };
    expectation = {
      locale = null;
      time_zone = null;
    };
  }
  {
    name = "android is an option a flavor may leave out";
    outcome = android.adapters.name;
    expectation = "list";
  }
  {
    name = "replacing the container of android costs an activation";
    outcome = android.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "android belongs to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a flavor selects its runtimes of Android side by side as a list of adapters";
    outcome = {
      cardinality = android.adapters.name;
      inherit (android) entry;
    };
    expectation = {
      cardinality = "list";
      entry = null;
    };
  }
  {
    name = "the display of android leaves its density and its size to android";
    outcome = (filled { }).display;
    expectation = {
      density = null;
      size = {
        width = null;
        height = null;
      };
    };
  }
  {
    name = "a display that states its width retains the height of android";
    outcome = (filled { display.size.width = 3840; }).display.size;
    expectation = {
      width = 3840;
      height = null;
    };
  }
  {
    name = "a density that is a text is refused";
    outcome = error_locations { display.density = "320"; };
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "display"
          "density"
        ];
      }
    ];
  }
  {
    name = "a size beside its width and its height is refused";
    outcome = error_locations { display.size.depth = 24; };
    expectation = [
      {
        variant = "field_excess";
        path = [
          "display"
          "size"
          "depth"
        ];
      }
    ];
  }
]
