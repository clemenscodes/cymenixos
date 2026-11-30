{ core, platform }:
let
  inherit (core.module_system) filling type;
  inherit (platform.tree.ports.flavors.applications.development.version_control)
    forges
    ;
  version_control = platform.tree.ports.flavors.applications.development.version_control;
  forge_dependency = version_control.dependencies.forges;
  errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = version_control.settings;
        inherit value;
      }
    );
  settings = filling {
    type = version_control.settings;
    value = { };
  };
  marker_name = marker: marker.name;
  author = {
    name = "Alice";
    mail_address = "alice@example.com";
  };
in
[
  {
    name = "the version control of a flavor is an option";
    outcome = version_control.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the version control needs an activation";
    outcome = version_control.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the version control belongs to a person";
    outcome = map marker_name version_control.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the version control has no entry";
    outcome = version_control.entry;
    expectation = null;
  }
  {
    name = "the version control states no author and no signature by default";
    outcome = {
      inherit (settings) author signature;
    };
    expectation = {
      author = null;
      signature = null;
    };
  }
  {
    name = "an author with a name and a mail address conforms";
    outcome = errors { inherit author; };
    expectation = [ ];
  }
  {
    name = "an author without a mail address misses a field";
    outcome = errors { author.name = "Alice"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a signature names its key";
    outcome = errors { signature.key = "ABCD1234"; };
    expectation = [ ];
  }
  {
    name = "the key of a signature is a text, never a number";
    outcome = errors { signature.key = 1234; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an editor is no setting of the version control";
    outcome = errors { editor = "nvim"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the version control depends on every forge by its name";
    outcome = {
      inherit (forge_dependency) variant;
      element = forge_dependency.element.variant;
    };
    expectation = {
      variant = "map";
      element = "adapter";
    };
  }
  {
    name = "the forges the version control depends on are the forges below it";
    outcome = forge_dependency.element.port.entry;
    expectation = "forge";
  }
]
