{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos) type;
  inherit (cymenixos.tree.ports.flavors.network.remote) desktop;
  errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = desktop.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a remote desktop states the exception of the region alone";
    outcome = attrNames desktop.settings.fields;
    expectation = [ "region" ];
  }
  {
    name = "a remote desktop may decline the region of its users";
    outcome = errors { region.presence = "absence"; };
    expectation = [ ];
  }
  {
    name = "an empty remote desktop conforms";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "a remote desktop is no setting that the port does not declare";
    outcome = errors { port = 47989; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a remote desktop is an option of the flavor";
    outcome = desktop.presence.name;
    expectation = "option";
  }
  {
    name = "a remote desktop belongs to the machine";
    outcome = map (marker: marker.name) desktop.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name =
      "a remote desktop reads the login, the graphics of its flavor, and the sound and the"
      + " region of every user of its flavor";
    outcome = attrNames desktop.dependencies;
    expectation = [
      "audio"
      "graphics"
      "login"
      "region"
    ];
  }
  {
    name = "the cost of a remote desktop is its activation";
    outcome = desktop.adapter_cost.name;
    expectation = "activation";
  }
]
