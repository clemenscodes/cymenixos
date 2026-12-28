{ cymenixos, ... }:
let
  inherit (builtins) head;
  inherit (cymenixos) filling type;
  remapping = import ../peripherals/input/remapping { inherit cymenixos; };
  printing = import ../peripherals/printing { inherit cymenixos; };
  bluetooth = import ../radio/bluetooth { inherit cymenixos; };
  graphics = import ../graphics { inherit cymenixos; };
  modifier_map = {
    name = "CapsLock to Control and Escape";
    key = "CAPSLOCK";
    modifier.key = "CONTROL_L";
    tap.key = "ESC";
  };
  filled =
    structure: value:
    filling {
      type = structure;
      inherit value;
    };
  error_variants =
    structure: value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = structure;
        inherit value;
      }
    );
  remapping_settings = filled remapping.settings {
    modifier_maps = [ modifier_map ];
  };
  printing_settings = filled printing.settings { };
  low_energy_settings = filled bluetooth.settings {
    controller.mode = "low_energy";
  };
in
[
  {
    name = "a modifier map taps within 120 milliseconds by default";
    outcome = (head remapping_settings.modifier_maps).tap.timeout_milliseconds;
    expectation = 120;
  }
  {
    name = "a modifier map without the key of its modifier misses a field";
    outcome = error_variants remapping.settings {
      modifier_maps = [ (modifier_map // { modifier = { }; }) ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a print server leaves its addresses to its adapter by default";
    outcome = printing_settings.addresses;
    expectation = {
      server = null;
      clients = null;
    };
  }
  {
    name = "a new printer is shared with the machine alone by default";
    outcome = printing_settings.default_sharing;
    expectation = "machine";
  }
  {
    name = "a bluetooth controller left out is dual, without fast connection and automatic power";
    outcome = (filled bluetooth.settings { }).controller;
    expectation = {
      mode = "dual_mode";
      fast_connection = false;
      automatic_power = false;
    };
  }
  {
    name = "a bluetooth controller retains the defaults it leaves out";
    outcome = low_energy_settings.controller;
    expectation = {
      mode = "low_energy";
      fast_connection = false;
      automatic_power = false;
    };
  }
  {
    name = "a bluetooth controller refuses a mode beside its three modes";
    outcome = error_variants bluetooth.settings { controller.mode = "triple"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "every graphics device of a flavor is an entry with its adapter";
    outcome = graphics.entry;
    expectation = "device";
  }
]
