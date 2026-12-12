{ cymenixos, platform, ... }:
let
  inherit (cymenixos.tree) nodes;
  inherit (cymenixos)
    filling
    type
    ;
  libinput = nodes."flavors/input/pointer".adapters.libinput;
  pointer =
    value:
    filling {
      type = libinput.port.settings;
      inherit value;
    };
  interface =
    value: (libinput.implementation { node = pointer value; }).interface;
  flat_pointer = {
    acceleration = "flat_profile";
    scrolling = "traditional_scrolling";
    tapping = "presence";
    handedness = "left_hand";
    typing.suppression = "absence";
    middle_button.emulation = "presence";
    click.method = "finger_count";
  };
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  pointer_flavor.input.pointer.adapter = "libinput";
  flat_preference.input.pointer.acceleration = "flat_profile";
  pointer_instance =
    arguments:
    fixture.instance (
      {
        flavor = pointer_flavor;
        scope = "input";
        key = "pointer";
      }
      // arguments
    );
  preferred_acceleration =
    user:
    (pointer_instance {
      alice = flat_preference;
      inherit user;
    }).interface.acceleration;
in
[
  {
    name = "libinput offers the pointer of its port";
    outcome = interface flat_pointer;
    expectation = flat_pointer;
  }
  {
    name = "libinput leaves every value to the device by default";
    outcome = interface { };
    expectation = {
      acceleration = null;
      scrolling = null;
      tapping = null;
      handedness = null;
      typing.suppression = null;
      middle_button.emulation = null;
      click.method = null;
    };
  }
  {
    name = "the interface of libinput conforms to the port of the pointer";
    outcome = type.errors {
      type = libinput.port.interface;
      value = interface flat_pointer;
    };
    expectation = [ ];
  }
  {
    name = "libinput contributes nothing";
    outcome = (libinput.implementation { node = pointer { }; }) ? contributions;
    expectation = false;
  }
  {
    name = "a machine with libinput as the pointer of alice and bob assembles";
    outcome = (pointer_instance { }).errors;
    expectation = [ ];
  }
  {
    name = "the acceleration alice prefers wins, and bob leaves it open";
    outcome = {
      alice = preferred_acceleration "alice";
      bob = preferred_acceleration "bob";
    };
    expectation = {
      alice = "flat_profile";
      bob = null;
    };
  }
]
