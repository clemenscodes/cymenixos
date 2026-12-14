{ cymenixos, ... }:
let
  inherit (cymenixos)
    filling
    type
    ;
  pointer = import ../. { inherit cymenixos; };
  error_variant = stated_error: stated_error.variant;
  errors =
    structure: value:
    map error_variant (
      type.errors {
        type = structure;
        inherit value;
      }
    );
  marker_name = marker: marker.name;
  filled_settings = filling {
    type = pointer.settings;
    value = { };
  };
in
[
  {
    name = "the pointer of a flavor is an option";
    outcome = pointer.adapters.name;
    expectation = "optional";
  }
  {
    name = "replacing the adapter of the pointer costs an activation";
    outcome = pointer.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the pointer is a role of a user";
    outcome = map marker_name pointer.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a pointer leaves its behavior to the device by default";
    outcome = filled_settings;
    expectation = {
      acceleration = null;
      natural_scrolling = null;
      tapping = null;
      handedness = null;
      typing.suppression = null;
      middle_button.emulation = null;
      click.method = null;
    };
  }
  {
    name = "tapping, the left hand, typing, the middle button and clicks conform";
    outcome = errors pointer.settings {
      tapping = true;
      handedness = "left_hand";
      typing.suppression = false;
      middle_button.emulation = true;
      click.method = "finger_count";
    };
    expectation = [ ];
  }
  {
    name = "tapping is a boolean, never a text";
    outcome = errors pointer.settings { tapping = "presence"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a hand that is neither right nor left is a mismatch";
    outcome = errors pointer.settings { handedness = "both_hands"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the method of a click is button areas or a count of fingers";
    outcome = errors pointer.settings { click.method = "clickfinger"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a flat profile and natural scrolling conform";
    outcome = errors pointer.settings {
      acceleration = "flat_profile";
      natural_scrolling = true;
    };
    expectation = [ ];
  }
  {
    name = "an acceleration is a profile, never a bare adjective";
    outcome = errors pointer.settings { acceleration = "flat"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the natural scrolling is a boolean, never a kind of scrolling";
    outcome = errors pointer.settings { natural_scrolling = "natural_scrolling"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the interface of a pointer without its natural scrolling misses a field";
    outcome = errors pointer.interface {
      acceleration = null;
      tapping = null;
      handedness = null;
      typing.suppression = null;
      middle_button.emulation = null;
      click.method = null;
    };
    expectation = [ "field_absence" ];
  }
]
