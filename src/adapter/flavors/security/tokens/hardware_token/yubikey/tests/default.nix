{ cymenixos, ... }:
let
  inherit (builtins)
    filter
    head
    match
    parseDrvName
    ;
  yubikey =
    cymenixos.tree.nodes."flavors/security/tokens/hardware_token".adapters.yubikey;
  yielded = yubikey.implementation {
    node = { };
    settings = { };
    contributions = [ ];
  };
  receiver_key = contribution: contribution.receiver.key;
  receiving = key: contribution: receiver_key contribution == key;
  value_for = key: (head (filter (receiving key) yielded.contributions)).value;
  devices = value_for "flavors.(flavor).hardware.devices";
  account_services = value_for "flavors.(flavor).session.account_services";
  hierarchy = value_for "flavors.(flavor).base.hierarchy";
  store_name = text: head (match "/nix/store/[a-z0-9]{32}-(.*)" text);
  package_name = package: (parseDrvName (store_name "${package}")).name;
  detector = head account_services.services.graphical_session;
in
[
  {
    name = "a yubikey declares no setting and runs nothing as root on its arrival";
    outcome = yubikey.settings.fields;
    expectation = { };
  }
  {
    name = "a yubikey contributes to the devices, the account services and the hierarchy";
    outcome = map receiver_key yielded.contributions;
    expectation = [
      "flavors.(flavor).hardware.devices"
      "flavors.(flavor).session.account_services"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "a yubikey hands the devices the rules of personalization and scdaemon";
    outcome = map package_name devices.rules.derivations;
    expectation = [
      "yubikey-personalization"
      "scdaemon-udev-rules"
    ];
  }
  {
    name = "the touch detector of a yubikey is a service of the graphical session";
    outcome = detector.name;
    expectation = "yubikey_touch_detector";
  }
  {
    name = "the touch detector notifies through the library of notifications";
    outcome = detector.invocation.environment.YUBIKEY_TOUCH_DETECTOR_LIBNOTIFY;
    expectation = "1";
  }
  {
    name =
      "the touch detector never takes the socket of the agent of SSH, since a restart of that"
      + " agent would leave its proxy accepting no connection";
    outcome = detector.invocation.environment.YUBIKEY_TOUCH_DETECTOR_NOSSH;
    expectation = "1";
  }
  {
    name = "a yubikey hands the hierarchy the tools of the keys";
    outcome = map package_name hierarchy.programs;
    expectation = [
      "python3.14-yubikey-manager"
      "yubikey-personalization"
      "yubikey-touch-detector"
      "yubioath-flutter"
      "yubico-piv-tool"
      "gnupg"
    ];
  }
]
