{ cymenixos, ... }:
let
  inherit (builtins) elemAt head;
  inherit (cymenixos)
    filling
    ;
  packages = {
    coreutils = "/coreutils";
    seatd = "/seatd";
  };
  seatd = import ../. {
    cymenixos = cymenixos // {
      inherit packages;
    };
  };
  settings = filling {
    type = seatd.settings;
    value = { };
  };
  yielded =
    login:
    seatd.implementation {
      inherit settings;
      dependencies = { inherit login; };
    };
  agetty_login.seats = "omission";
  elogind_login.seats = "management";
  inherit (yielded agetty_login) contributions;
  receiver_key = contribution: contribution.receiver.key;
  contribution_value = position: (elemAt contributions position).value;
  service = head (contribution_value 0).services;
  argument_text = argument: argument.text;
  error_variant = adapter_error: adapter_error.variant;
in
[
  {
    name = "seatd contributes to the init, the authorization and the hierarchy";
    outcome = map receiver_key contributions;
    expectation = [
      "flavors.(flavor).startup.init"
      "flavors.(flavor).security.authorization"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "seatd runs its daemon with the group of its socket";
    outcome = {
      inherit (service) name;
      inherit (service.invocation) program;
      arguments = map argument_text service.invocation.arguments;
    };
    expectation = {
      name = "seatd";
      program = "/seatd/bin/seatd";
      arguments = [
        "-g"
        "seat"
        "-l"
        "info"
      ];
    };
  }
  {
    name = "seatd is ready once its socket exists";
    outcome = {
      inherit (service.readiness) variant;
      inherit (service.readiness.probe) program;
      arguments = map argument_text service.readiness.probe.arguments;
    };
    expectation = {
      variant = "probe";
      program = "/coreutils/bin/test";
      arguments = [
        "-S"
        "/run/seatd.sock"
      ];
    };
  }
  {
    name = "seatd realizes the use of the seat through the group seat";
    outcome = (contribution_value 1).realizations;
    expectation = [
      {
        resource_name = "seat";
        actions = [ "use" ];
        group = "seat";
      }
    ];
  }
  {
    name = "seatd places the group seat in the hierarchy";
    outcome = (contribution_value 2).groups;
    expectation = [ "seat" ];
  }
  {
    name = "seatd serves a flavor without a login";
    outcome = (yielded null) ? contributions;
    expectation = true;
  }
  {
    name = "seatd beside a login that manages the seats is a second manager";
    outcome = map error_variant (yielded elogind_login).errors;
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the error of a second manager names the key of the adapter";
    outcome = (head (yielded elogind_login).errors).path;
    expectation = [ "adapter" ];
  }
]
