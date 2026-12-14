{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    head
    match
    parseDrvName
    ;
  inherit (cymenixos) type;
  pcscd =
    cymenixos.tree.nodes."flavors/security/tokens/smart_card".adapters.pcscd;
  yielded = pcscd.implementation {
    node = { };
    settings = { };
  };
  value_for = channel: head yielded.interface.realization.${channel};
  init = value_for "services";
  root_work = value_for "root";
  store_name = text: head (match "/nix/store/[a-z0-9]{32}-(.*)" text);
  package_name = program: (parseDrvName (store_name "${program}")).name;
  daemon = (head init.services).invocation;
  drivers_pattern = "/nix/store/[a-z0-9]{32}-ccid-[0-9.]+/pcsc/drivers";
in
[
  {
    name = "pcscd declares no settings of its own";
    outcome = pcscd.settings.fields;
    expectation = { };
  }
  {
    name = "an empty value conforms to the settings of pcscd";
    outcome = type.errors {
      type = pcscd.settings;
      value = { };
    };
    expectation = [ ];
  }
  {
    name = "pcscd offers its realization in the channels services, authorization and root";
    outcome = attrNames yielded.interface.realization;
    expectation = [
      "authorization"
      "root"
      "services"
    ];
  }
  {
    name = "pcscd shares every card among the programs as a daemon";
    outcome = yielded.interface.access;
    expectation = "shared_daemon";
  }
  {
    name = "pcscd offers the card server of the package as its standalone server";
    outcome = baseNameOf yielded.interface.standalone_server;
    expectation = "card-server";
  }
  {
    name = "pcscd is a service of the init named pcscd";
    outcome = map (service: service.name) init.services;
    expectation = [ "pcscd" ];
  }
  {
    name = "the daemon pcscd stays in the foreground";
    outcome = map (argument: argument.text) daemon.arguments;
    expectation = [ "--foreground" ];
  }
  {
    name = "the daemon pcscd reads its drivers from the package ccid";
    outcome = match drivers_pattern daemon.environment.PCSCLITE_HP_DROPDIR != null;
    expectation = true;
  }
  {
    name = "pcscd offers the root its run directory";
    outcome = root_work.directories;
    expectation = [ { path = "/run/pcscd"; } ];
  }
  {
    name = "pcscd leaves the configuration of scdaemon to the key agent";
    outcome = root_work ? configuration_files;
    expectation = false;
  }
  {
    name = "pcscd realizes the use of a smart card through the actions of pcsc-lite";
    outcome = (value_for "authorization").realizations;
    expectation = [
      {
        resource_name = "smart_card";
        actions = [ "use" ];
        action_identities = [
          "org.debian.pcsc-lite.access_pcsc"
          "org.debian.pcsc-lite.access_card"
        ];
      }
    ];
  }
  {
    name = "pcscd offers the root the packages pcsclite and ccid";
    outcome = map package_name root_work.programs;
    expectation = [
      "pcsclite-with-polkit"
      "ccid"
    ];
  }
  {
    name = "pcscd queries polkit, whose actions the authorization receives";
    outcome = map package_name (value_for "authorization").providers;
    expectation = [ "pcsclite-with-polkit" ];
  }
]
