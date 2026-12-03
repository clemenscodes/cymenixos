{ cymenixos }:
let
  inherit (cymenixos) cost presence type;
  secrets = import ../. { inherit cymenixos; };
  variants =
    structure_type: value:
    let
      stated_errors = type.errors {
        type = structure_type;
        inherit value;
      };
      variant = stated_error: stated_error.variant;
    in
    map variant stated_errors;
  settings_errors = variants secrets.settings;
  interface_errors = variants secrets.interface;
  marker_name = marker: marker.name;
in
[
  {
    name = "the secrets of a person belong to an account";
    outcome = map marker_name secrets.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "an adapter of the secrets of a person costs an activation";
    outcome = secrets.adapter_cost;
    expectation = cost.activation;
  }
  {
    name = "a flavor may leave out the secrets of a person";
    outcome = secrets.presence;
    expectation = presence.option;
  }
  {
    name = "the secrets of a person have no entry";
    outcome = secrets.entry;
    expectation = null;
  }
  {
    name = "a person decrypts no secret by default";
    outcome = secrets.settings.fields.names.default;
    expectation = [ ];
  }
  {
    name = "a secret is named by a text whose slashes nest it";
    outcome = settings_errors { names = [ "mail/password" ]; };
    expectation = [ ];
  }
  {
    name = "the names of the secrets are a list, never one text";
    outcome = settings_errors { names = "mail/password"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the secrets of a person refuse a setting they do not declare";
    outcome = settings_errors { encrypted_file = "/home/alice/secrets.yaml"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the interface of the secrets states the directory of the decrypted files";
    outcome = interface_errors { directory = ".config/sops-nix/secrets"; };
    expectation = [ ];
  }
  {
    name = "the directory of the secrets is a text, never a number";
    outcome = interface_errors { directory = 1000; };
    expectation = [ "type_mismatch" ];
  }
]
