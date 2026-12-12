{ core }:
let
  inherit (core.module_system) filling type;
  inherit (core.network.structures) ethernet wifi;
  network = filling {
    type = wifi.network;
    value = {
      name = "home";
      passphrase.file = "/run/secrets/home_passphrase";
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
  passphrase_variants =
    passphrase:
    let
      arguments = {
        type = wifi.network;
        value = {
          name = "home";
          inherit passphrase;
        };
      };
      type_errors = type.errors arguments;
      rule_errors = type.specification_errors arguments;
      passphrase_errors = if type_errors == [ ] then rule_errors else type_errors;
    in
    map (passphrase_error: passphrase_error.variant) passphrase_errors;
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
    name = "an opening of the firewall states no range and admits every source by default";
    outcome =
      let
        filled_opening = filling {
          type = core.network.structures.firewall.opening;
          value = dns_opening;
        };
      in
      {
        inherit (filled_opening) range sources;
      };
    expectation = {
      range = null;
      sources = [ ];
    };
  }
  {
    name = "an opening of a range from its first to its last port conforms";
    outcome = opening_variants {
      protocol = "user_datagram_protocol";
      range = {
        first = 60000;
        last = 61000;
      };
    };
    expectation = [ ];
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
      fixed_address_version_4 = null;
    };
  }
  {
    name = "a wifi network reads its passphrase from its file or from a variable of its secrets";
    outcome = map passphrase_variants [
      { file = "/run/secrets/home_passphrase"; }
      { variable = "home_psk"; }
    ];
    expectation = [
      [ ]
      [ ]
    ];
  }
  {
    name = "a wifi network states exactly one source of its passphrase, and a variable by its name";
    outcome = map passphrase_variants [
      { }
      {
        file = "/run/secrets/home_passphrase";
        variable = "home_psk";
      }
      { variable = "home psk\" accept"; }
    ];
    expectation = [
      [ "type_mismatch" ]
      [ "type_mismatch" ]
      [ "type_mismatch" ]
    ];
  }
  {
    name = "a wifi network names the source of its passphrase, never the text";
    outcome = map (network_error: network_error.variant) (
      type.errors {
        type = wifi.network;
        value = {
          name = "home";
          passphrase = "a passphrase in the store";
        };
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a wired network has the priority 0 and addresses automatically by default";
    outcome = filling {
      type = ethernet.network;
      value = { };
    };
    expectation = {
      start = "automatic";
      priority = 0;
      addressing = {
        internet_protocol_version_4 = "automatic";
        internet_protocol_version_6 = "automatic";
        fixed_address_version_4 = null;
      };
    };
  }
  {
    name = "the wired networks of a connection are a map of profiles, none by default";
    outcome = filling {
      type = ethernet.settings;
      value = { };
    };
    expectation.networks = { };
  }
]
