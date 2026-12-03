{ cymenixos, ... }:
let
  inherit (builtins) length;
  inherit (cymenixos)
    filling
    type
    ;
  fonts = cymenixos.tree.nodes."flavors/display/fonts".port;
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
    name = "the fonts replace no family and prefer emoji by default";
    outcome =
      let
        settings = filled {
          inherit families;
          replacement.family = "Iosevka";
        };
      in
      {
        inherit (settings.families) emoji;
        inherit (settings.replacement) families;
      };
    expectation = {
      emoji = "Noto Color Emoji";
      families = [ ];
    };
  }
  {
    name = "the fonts install three families of fonts by default";
    outcome =
      length
        (filled {
          inherit families;
          replacement.family = "Iosevka";
        }).packages;
    expectation = 3;
  }
  {
    name = "a list of derivations conforms as the packages of the fonts";
    outcome = errors {
      inherit families;
      replacement.family = "Iosevka";
      packages = [ ];
    };
    expectation = [ ];
  }
  {
    name = "a package of the fonts that is no derivation is a mismatch";
    outcome = errors {
      inherit families;
      replacement.family = "Iosevka";
      packages = [ "Iosevka" ];
    };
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
    name = "fonts without their replacement miss a field";
    outcome = errors { inherit families; };
    expectation = [ "field_absence" ];
  }
  {
    name = "fonts without their families miss a field";
    outcome = errors { replacement.family = "Iosevka"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a family that is no text is a mismatch";
    outcome = errors {
      families = families // {
        serif = 12;
      };
      replacement.family = "Iosevka";
    };
    expectation = [ "type_mismatch" ];
  }
]
