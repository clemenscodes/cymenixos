{ cymenixos, ... }:
let
  inherit (builtins)
    filter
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
    contributions = [ ];
  };
  receiver_key = contribution: contribution.receiver.key;
  receiving = key: contribution: receiver_key contribution == key;
  value_for = key: (head (filter (receiving key) yielded.contributions)).value;
  init = value_for "flavors.(flavor).startup.init";
  hierarchy = value_for "flavors.(flavor).base.hierarchy";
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
    name = "pcscd contributes to the init, the authorization and the hierarchy";
    outcome = map receiver_key yielded.contributions;
    expectation = [
      "flavors.(flavor).startup.init"
      "flavors.(flavor).security.authorization"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "pcscd shares every card among the programs as a daemon";
    outcome = yielded.interface;
    expectation.access = "shared_daemon";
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
    name = "pcscd hands the hierarchy its run directory";
    outcome = hierarchy.directories;
    expectation = [ { path = "/run/pcscd"; } ];
  }
  {
    name = "pcscd leaves the configuration of scdaemon to the key agent";
    outcome = hierarchy ? configuration_files;
    expectation = false;
  }
  {
    name = "pcscd realizes the use of a smart card through the actions of pcsc-lite";
    outcome = (value_for "flavors.(flavor).security.authorization").realizations;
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
    name = "pcscd hands the hierarchy the packages pcsclite and ccid";
    outcome = map package_name hierarchy.programs;
    expectation = [
      "pcsclite-with-polkit"
      "ccid"
    ];
  }
  {
    name = "pcscd queries polkit, whose actions the authorization receives";
    outcome = map package_name (value_for "flavors.(flavor).security.authorization")
    .providers;
    expectation = [ "pcsclite-with-polkit" ];
  }
]
