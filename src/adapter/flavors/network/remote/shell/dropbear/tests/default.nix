{ cymenixos, ... }:
let
  inherit (builtins) head;
  dropbear =
    cymenixos.tree.nodes."flavors/network/remote/shell".adapters.dropbear;
  login_outcome =
    password: remote_forwarding: authorized_keys:
    dropbear.implementation {
      node = {
        inherit authorized_keys;
        ports = [ 22 ];
        host_key.file = "/etc/dropbear/host_key";
        login = { inherit password; };
      };
      settings = { inherit remote_forwarding; };
    };
  forwarding_outcome = login_outcome false;
  outcome = forwarding_outcome false;
  forwarding_service =
    remote_forwarding:
    head
      (head (forwarding_outcome remote_forwarding { }).interface.realization.services)
      .services;
  service = forwarding_service false;
  service_arguments =
    stated: map (argument: argument.text) stated.invocation.arguments;
in
[
  {
    name = "dropbear runs one service for every port with the host key of the port";
    outcome = {
      inherit (service) name;
      arguments = map (argument: argument.text) service.invocation.arguments;
    };
    expectation = {
      name = "dropbear-22";
      arguments = [
        "-F"
        "-E"
        "-s"
        "-j"
        "-k"
        "-r"
        "/etc/dropbear/host_key"
        "-p"
        "22"
      ];
    };
  }
  {
    name = "dropbear admits remote forwardings where its settings admit them";
    outcome = service_arguments (forwarding_service true);
    expectation = [
      "-F"
      "-E"
      "-s"
      "-j"
      "-r"
      "/etc/dropbear/host_key"
      "-p"
      "22"
    ];
  }
  {
    name = "dropbear admits passwords where the login of the port accepts them";
    outcome = service_arguments (
      head
        (head (login_outcome true false { }).interface.realization.services).services
    );
    expectation = [
      "-F"
      "-E"
      "-j"
      "-k"
      "-r"
      "/etc/dropbear/host_key"
      "-p"
      "22"
    ];
  }
  {
    name = "the keys of an account beside root are an error";
    outcome =
      map cymenixos.error.description
        (outcome { alice = [ "key" ]; }).errors;
    expectation = [
      (
        "authorized_keys.alice: expected keys of root alone, the one account of a system "
        + "that dropbear admits, found keys of the account alice"
      )
    ];
  }
]
