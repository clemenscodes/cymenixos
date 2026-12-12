{ cymenixos, ... }:
let
  inherit (builtins) attrNames removeAttrs;
  inherit (cymenixos) filling type;
  inherit (cymenixos.ports.flavors.appearance) theme;
  lighting = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) lighting.markers;
  filled_settings =
    value:
    filling {
      type = lighting.settings;
      inherit value;
    };
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = lighting.settings;
        inherit value;
      }
    );
  memory = {
    controller.name = "Corsair Dominator Titanium RGB DDR5";
    looks.illumination.effect = "Rainbow Wave";
  };
  memory_look = look: {
    devices.memory = memory // {
      looks.illumination = look;
    };
  };
  filled_memory =
    (filled_settings { devices = { inherit memory; }; }).devices.memory;
  board = {
    controller = {
      name = "ASUS ROG CROSSHAIR X870E HERO";
      serial = "0123456789";
    };
    looks = {
      illumination = {
        effect = "Static";
        colors = [ "FFFFFF" ];
        brightness_percent = 50;
        direction = "left";
      };
      darkness = {
        effect = "Static";
        colors = [ "000000" ];
        brightness_percent = 0;
      };
    };
    zones.header = {
      name = "Addressable RGB Header 1";
      size = 60;
    };
  };
in
[
  {
    name = "the lighting costs an activation to change";
    outcome = lighting.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the lighting is an option a flavor may leave out";
    outcome = lighting.presence.name;
    expectation = "option";
  }
  {
    name = "the lighting belongs to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a flavor selects its services of the lighting side by side as a list of adapters";
    outcome = {
      cardinality = lighting.adapters.name;
      inherit (lighting) entry;
    };
    expectation = {
      cardinality = "list";
      entry = null;
    };
  }
  {
    name = "a flavor names no lit device and switches nothing by default";
    outcome = removeAttrs (filled_settings { }) [ "appearance" ];
    expectation = {
      devices = { };
      schedule = {
        illumination = null;
        darkness = null;
      };
    };
  }
  {
    name = "the lighting reads the theme of the flavor";
    outcome =
      lighting.dependencies == {
        theme = type.option (type.adapter theme);
      };
    expectation = true;
  }
  {
    name = "the lighting states no exception of the theme by default";
    outcome = (filled_settings { }).appearance.theme.presence;
    expectation = null;
  }
  {
    name = "an exception may decline the theme for the lighting";
    outcome = setting_variants { appearance.theme.presence = "absence"; };
    expectation = [ ];
  }
  {
    name = "a device states the name of its controller and its look while on";
    outcome = filled_memory;
    expectation = {
      controller = {
        name = "Corsair Dominator Titanium RGB DDR5";
        serial = null;
      };
      looks = {
        illumination = {
          effect = "Rainbow Wave";
          colors = [ ];
          speed_percent = null;
          brightness_percent = null;
          direction = null;
        };
        darkness = null;
      };
      zones = { };
    };
  }
  {
    name = "a device with its serial, its darkness and its zones conforms";
    outcome = setting_variants { devices = { inherit board; }; };
    expectation = [ ];
  }
  {
    name = "a schedule switches the lighting at an hour and a minute";
    outcome =
      (filled_settings {
        schedule = {
          darkness.hour = 23;
          illumination = {
            hour = 8;
            minute = 30;
          };
        };
      }).schedule;
    expectation = {
      darkness = {
        hour = 23;
        minute = 0;
      };
      illumination = {
        hour = 8;
        minute = 30;
      };
    };
  }
  {
    name = "a device without its controller misses a field";
    outcome = setting_variants {
      devices.memory.looks.illumination.effect = "Static";
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a device without its look while on misses a field";
    outcome = setting_variants { devices.memory.controller.name = "DRAM"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a look without its effect misses a field";
    outcome = setting_variants (memory_look {
      colors = [ "FFFFFF" ];
    });
    expectation = [ "field_absence" ];
  }
  {
    name = "a direction beside the six of a look is refused";
    outcome = setting_variants (memory_look {
      effect = "Rainbow Wave";
      direction = "clockwise";
    });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a brightness that is a text is refused";
    outcome = setting_variants (memory_look {
      effect = "Static";
      brightness_percent = "50";
    });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a zone without its size misses a field";
    outcome = setting_variants {
      devices.board = board // {
        zones.header.name = "Addressable RGB Header 1";
      };
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a time of the schedule without its hour misses a field";
    outcome = setting_variants { schedule.darkness.minute = 30; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a setting that the port does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the lighting offers the commands of its status, its toggle and its brightness";
    outcome = attrNames lighting.interface.fields.commands.type.fields;
    expectation = [
      "brightness"
      "status"
      "toggle"
    ];
  }
]
