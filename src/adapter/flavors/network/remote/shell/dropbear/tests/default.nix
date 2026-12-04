{ cymenixos, ... }:
let
  inherit (builtins) head;
  dropbear =
    cymenixos.tree.nodes."flavors/network/remote/shell".adapters.dropbear;
  outcome =
    authorized_keys:
    dropbear.implementation {
      node = {
        inherit authorized_keys;
        ports = [ 22 ];
        host_key.file = "/etc/dropbear/host_key";
      };
    };
  service = head (head (outcome { }).contributions).value.services;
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
