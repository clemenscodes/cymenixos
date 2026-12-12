{ cymenixos, ... }:
let
  inherit (builtins) attrNames head;
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.ports.flavors.security.authentication) stack;
  work = stack.reception.structure;
  errors =
    value:
    map (work_error: work_error.variant) (
      type.errors {
        type = work;
        inherit value;
      }
    );
  filled = filling {
    type = work;
    value.services = [ { name = "login"; } ];
  };
  marker_name = marker: marker.name;
in
[
  {
    name = "the stack of authentication is a requirement of its flavor";
    outcome = stack.presence.name;
    expectation = "requirement";
  }
  {
    name = "the stack of authentication belongs to the machine";
    outcome = map marker_name stack.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the stack receives the work of authentication";
    outcome = work.name;
    expectation = "authentication work";
  }
  {
    name = "a service of the stack opens a login session by default";
    outcome = (head filled.services).session;
    expectation = "login";
  }
  {
    name = "a service of the stack refuses the empty password by default";
    outcome = (head filled.services).empty_password;
    expectation = "refusal";
  }
  {
    name = "a service requests the authentication of the machine authority by default";
    outcome = (head filled.services).machine_authority;
    expectation = "authentication";
  }
  {
    name = "a service without a name misses a field";
    outcome = errors { services = [ { } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a service refuses a session beside login and none";
    outcome = errors {
      services = [
        {
          name = "login";
          session = "remote";
        }
      ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a participant refuses a phase beside the three phases";
    outcome = errors {
      participants = [
        {
          kind = "keyring";
          kinds.keyring = { };
          phase = "account";
        }
      ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a factor of its kind with the settings of its kind conforms";
    outcome = errors {
      factors = [
        {
          kind = "u2f";
          kinds.u2f.key_file = "/etc/u2f_keys";
          module = "/pam_u2f/lib/security/pam_u2f.so";
        }
      ];
    };
    expectation = [ ];
  }
  {
    name = "a factor that names a module without its kind is an error";
    outcome = errors { factors = [ { module = "pam_example.so"; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a factor that names its kind without the module of its contributor is an error";
    outcome = errors {
      factors = [
        {
          kind = "u2f";
          kinds.u2f.key_file = "/etc/u2f_keys";
        }
      ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "the stack receives no list of registrations beside the participants";
    outcome = errors { registrations = [ "/pam_elogind.so" ]; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the stack reads no home of a user, which the user can change";
    outcome = attrNames stack.dependencies;
    expectation = [ ];
  }
]
