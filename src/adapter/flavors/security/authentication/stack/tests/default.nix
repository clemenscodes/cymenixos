{ cymenixos, ... }:
let
  inherit (builtins) attrNames head;
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.ports.flavors.security.authentication) stack;
  work = cymenixos.linux.structures.channels.authentication;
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
  u2f_module = {
    path = "/pam_u2f/lib/security/pam_u2f.so";
    arguments = [ "authfile=/etc/u2f_keys" ];
  };
in
[
  {
    name = "the stack of authentication is an option of its flavor";
    outcome = stack.adapters.name;
    expectation = "optional";
  }
  {
    name = "the stack states no interface of modules, which only its adapter knows";
    outcome = attrNames stack.interface.fields;
    expectation = [ ];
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
    expectation = false;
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
          phase = "account";
          modules = { };
        }
      ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a factor with the modules of its provider conforms";
    outcome = errors {
      factors = [
        {
          purposes = [ "elevation" ];
          modules.pam = u2f_module;
        }
      ];
    };
    expectation = [ ];
  }
  {
    name = "a factor without the modules of its provider is an error";
    outcome = errors { factors = [ { purposes = [ "console_login" ]; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a factor names no service of a stack, only purposes";
    outcome = errors {
      factors = [
        {
          services = [ "sudo" ];
          modules.pam = u2f_module;
        }
      ];
    };
    expectation = [ "field_excess" ];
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
