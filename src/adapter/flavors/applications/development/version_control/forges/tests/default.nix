{ cymenixos }:
let
  inherit (cymenixos) filling type;
  forges =
    cymenixos.tree.ports.flavors.applications.development.version_control.forges;
  errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = forges.interface;
        inherit value;
      }
    );
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = forges.settings;
        inherit value;
      }
    );
  interface = filling {
    type = forges.interface;
    value = { };
  };
  marker_name = marker: marker.name;
  invocation = cymenixos.process.invocation "/usr/bin/gh" [
    "auth"
    "git-credential"
  ];
in
[
  {
    name = "the forges of the version control are an option";
    outcome = forges.presence.name;
    expectation = "option";
  }
  {
    name = "a change of a forge needs an activation";
    outcome = forges.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the forges belong to a person";
    outcome = map marker_name forges.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "an entry of the forges is a forge";
    outcome = forges.adapters.name;
    expectation = "list";
  }
  {
    name = "the forges state no protocol by default and know ssh and https alone";
    outcome = {
      inherit
        (filling {
          type = forges.settings;
          value = { };
        })
        protocol
        ;
      errors = settings_errors { protocol = "git"; };
    };
    expectation = {
      protocol = null;
      errors = [ "type_mismatch" ];
    };
  }
  {
    name = "a forge offers no credential by default";
    outcome = interface.credentials;
    expectation = [ ];
  }
  {
    name = "a credential names its address and the invocation of its program";
    outcome = errors {
      credentials = [
        {
          address = "https://github.com";
          inherit invocation;
        }
      ];
    };
    expectation = [ ];
  }
  {
    name = "a credential without its invocation misses a field";
    outcome = errors {
      credentials = [ { address = "https://github.com"; } ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "the invocation of a credential is no text of a command line";
    outcome = errors {
      credentials = [
        {
          address = "https://github.com";
          invocation = "gh auth git-credential";
        }
      ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the exception of the appearance states no color by default";
    outcome =
      (filling {
        type = forges.settings;
        value = { };
      }).appearance.theme.palette.accent;
    expectation = null;
  }
  {
    name = "a color of the exception of the appearance is a text, never a number";
    outcome = settings_errors { appearance.theme.palette.accent = 1; };
    expectation = [ "type_mismatch" ];
  }
]
