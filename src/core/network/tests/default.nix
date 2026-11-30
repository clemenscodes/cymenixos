{ core }:
let
  inherit (core.module_system) filling type;
  inherit (core.network.structures) wifi;
  network = filling {
    type = wifi.network;
    value = {
      name = "home";
      passphrase_file = "/run/secrets/home_passphrase";
    };
  };
  opening_variants =
    value:
    let
      arguments = {
        type = core.network.structures.firewall.work;
        value.openings = [ value ];
      };
      type_errors = type.errors arguments;
      rule_errors = type.specification_errors arguments;
      opening_errors = if type_errors == [ ] then rule_errors else type_errors;
    in
    map (opening_error: opening_error.variant) opening_errors;
  dns_opening = {
    protocol = "user_datagram_protocol";
    port = 53;
  };
in
[
  {
    name = "an opening of the firewall reaches every interface by default";
    outcome =
      (filling {
        type = core.network.structures.firewall.opening;
        value = dns_opening;
      }).interface;
    expectation = null;
  }
  {
    name = "an opening bound to an interface or to its prefix conforms";
    outcome = map opening_variants [
      (dns_opening // { interface = "virbr0"; })
      (dns_opening // { interface = "podman*"; })
    ];
    expectation = [
      [ ]
      [ ]
    ];
  }
  {
    name = "an interface beyond the name of an interface is refused";
    outcome = map opening_variants [
      (dns_opening // { interface = "virbr0\" accept"; })
      (dns_opening // { interface = "an-interface-name-too-long"; })
    ];
    expectation = [
      [ "type_mismatch" ]
      [ "type_mismatch" ]
    ];
  }
  {
    name = "a wifi network addresses IPv4 and IPv6 automatically by default";
    outcome = network.addressing;
    expectation = {
      internet_protocol_version_4 = "automatic";
      internet_protocol_version_6 = "automatic";
    };
  }
  {
    name = "a wifi network names the file of its passphrase, never the text";
    outcome = map (network_error: network_error.variant) (
      type.errors {
        type = wifi.network;
        value = {
          name = "home";
          passphrase = "a passphrase in the store";
        };
      }
    );
    expectation = [
      "field_excess"
      "field_absence"
    ];
  }
]
