{ cymenixos }:
let
  dictation = import ../. { inherit cymenixos; };
  inherit (cymenixos) filling type;
  inherit (cymenixos.process) invocation;
  marker_name = marker: marker.name;
  settings = filling {
    type = dictation.settings;
    value = { };
  };
in
[
  {
    name = "the dictation of a person is an option";
    outcome = dictation.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the dictation needs an activation";
    outcome = dictation.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the dictation belongs to an account";
    outcome = map marker_name dictation.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the dictation has no entry";
    outcome = dictation.entry;
    expectation = null;
  }
  {
    name = "the dictation leaves every setting to the program by default";
    outcome = settings;
    expectation = {
      chords = {
        toggle = null;
        cancellation = null;
      };
      output.target = null;
      notifications = {
        start = null;
        stop = null;
        transcription = null;
      };
      transcription = {
        punctuation = null;
        translation = null;
      };
      language = null;
      region = filling {
        type = cymenixos.region.structures.exception;
        value = { };
      };
    };
  }
  {
    name = "the dictation reads the region of the flavor where it has one";
    outcome =
      dictation.dependencies.region
      == type.option (type.adapter cymenixos.tree.ports.flavors.region);
    expectation = true;
  }
  {
    name = "the dictation reads the graphics of the flavor";
    outcome =
      dictation.dependencies.graphics
      == type.map (type.adapter cymenixos.tree.ports.flavors.hardware.graphics);
    expectation = true;
  }
  {
    name = "the interface of the dictation states the program that streams its state";
    outcome = type.errors {
      type = dictation.interface;
      value.status = invocation "/bin/voxtype" [
        "status"
        "--follow"
      ];
    };
    expectation = [ ];
  }
  {
    name = "the interface of the dictation without its status misses a field";
    outcome = map (stated_error: stated_error.variant) (
      type.errors {
        type = dictation.interface;
        value = { };
      }
    );
    expectation = [ "field_absence" ];
  }
]
