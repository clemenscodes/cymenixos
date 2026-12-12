{ cymenixos, ... }:
let
  inherit (cymenixos)
    filling
    type
    ;
  fonts = cymenixos.tree.nodes."flavors/display/fonts".port;
  inherit (cymenixos.ports.flavors) appearance;
  families = {
    monospace = "Iosevka";
    sans_serif = "Iosevka";
    serif = "Iosevka";
  };
  filled =
    value:
    filling {
      type = fonts.settings;
      inherit value;
    };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = fonts.settings;
        inherit value;
      }
    );
  marker_name = marker: marker.name;
in
[
  {
    name = "the fonts of a flavor are an option";
    outcome = fonts.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the fonts needs an activation";
    outcome = fonts.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the fonts belong to the machine";
    outcome = map marker_name fonts.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the fonts install, prefer, replace and render nothing by default";
    outcome = removeAttrs (filled { }) [ "appearance" ];
    expectation = {
      packages = [ ];
      families = {
        monospace = null;
        sans_serif = null;
        serif = null;
        emoji = null;
      };
      replacement = null;
      rendering = {
        hinting = null;
        antialiasing = null;
        subpixel = {
          order = null;
          filter = null;
        };
        bitmaps = null;
      };
    };
  }
  {
    name = "a replacement replaces no family by default";
    outcome = (filled { replacement.family = "Iosevka"; }).replacement.families;
    expectation = [ ];
  }
  {
    name = "a list of derivations conforms as the packages of the fonts";
    outcome = errors { packages = [ ]; };
    expectation = [ ];
  }
  {
    name = "a package of the fonts that is no derivation is a mismatch";
    outcome = errors { packages = [ "Iosevka" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "families and a replacement conform";
    outcome = errors {
      inherit families;
      replacement = {
        family = "Iosevka";
        families = [ "Arial" ];
      };
    };
    expectation = [ ];
  }
  {
    name = "a replacement without its family leaves the family to the font of text";
    outcome = (filled { replacement.families = [ "Arial" ]; }).replacement.family;
    expectation = null;
  }
  {
    name = "the fonts read the text, the monospace, the symbols and the serif of the appearance";
    outcome =
      fonts.dependencies.fonts == {
        text = type.map (type.adapter appearance.fonts.text);
        monospace = type.map (type.adapter appearance.fonts.monospace);
        symbols = type.map (type.adapter appearance.fonts.symbols);
        serif = type.map (type.adapter appearance.fonts.serif);
      };
    expectation = true;
  }
  {
    name = "the fonts state no exception of the appearance by default";
    outcome = (filled { }).appearance.fonts.text.presence;
    expectation = null;
  }
  {
    name = "a family that is no text is a mismatch";
    outcome = errors {
      families = families // {
        serif = 12;
      };
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "every hinting, antialiasing, subpixel and bitmap rule conforms";
    outcome = errors {
      rendering = {
        hinting = "slight_hinting";
        antialiasing = "absence";
        subpixel = {
          order = "vertical_bgr_order";
          filter = "no_filter";
        };
        bitmaps = "every_bitmap";
      };
    };
    expectation = [ ];
  }
  {
    name = "a style of hinting is a noun, never the bare word of fontconfig";
    outcome = errors { rendering.hinting = "hintslight"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "antialiasing is a presence or an absence, never a boolean";
    outcome = errors { rendering.antialiasing = true; };
    expectation = [ "type_mismatch" ];
  }
]
