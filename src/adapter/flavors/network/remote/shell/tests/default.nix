{ core }:
let
  inherit (core.module_system) filling type;
  shell = import ../. { inherit core; };
  variant = stated_error: stated_error.variant;
  errors =
    value:
    map variant (
      type.errors {
        type = shell.settings;
        inherit value;
      }
    );
  filled = filling {
    type = shell.settings;
    value = { };
  };
in
[
  {
    name = "a remote shell listens on port 22 by default";
    outcome = filled.ports;
    expectation = [ 22 ];
  }
  {
    name = "a remote shell keeps the host key of Ed25519 by default";
    outcome = filled.host_key;
    expectation = {
      file = "/etc/ssh/ssh_host_ed25519_key";
      comment = null;
    };
  }
  {
    name = "a remote shell authorizes no key by default";
    outcome = filled.authorized_keys;
    expectation = { };
  }
  {
    name = "a remote shell with ports and keys of an account conforms";
    outcome = errors {
      ports = [
        22
        2222
      ];
      authorized_keys.alice = [ "ssh-ed25519 AAAA alice" ];
    };
    expectation = [ ];
  }
  {
    name = "a port that is a text is no integer";
    outcome = errors { ports = [ "22" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the keys of an account are a list, never a single text";
    outcome = errors { authorized_keys.alice = "ssh-ed25519 AAAA alice"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a remote shell is no setting that the port does not declare";
    outcome = errors { banner = "hello"; };
    expectation = [ "field_excess" ];
  }
]
