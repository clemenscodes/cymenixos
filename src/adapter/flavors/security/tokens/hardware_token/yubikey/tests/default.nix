{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    filter
    head
    match
    parseDrvName
    ;
  yubikey =
    cymenixos.tree.nodes."flavors/security/tokens/hardware_token".adapters.yubikey;
  served =
    dependencies: notifications:
    yubikey.implementation {
      node = { inherit notifications; };
      settings = { };
      inherit dependencies;
      contributions = [ ];
    };
  silence = {
    notifications = { };
    panels = { };
  };
  service.sender = "/bin/notify-send";
  center = silence // {
    notifications.alice = service;
  };
  panel_center = silence // {
    panels."alice.panel".notifications = service;
  };
  declared = served silence;
  receiver_key = contribution: contribution.receiver.key;
  receiving = key: contribution: receiver_key contribution == key;
  value_in =
    yielded: key: (head (filter (receiving key) yielded.contributions)).value;
  yielded = declared null;
  value_for = value_in yielded;
  devices = value_for "flavors.(flavor).hardware.devices";
  hierarchy = value_for "flavors.(flavor).base.hierarchy";
  store_name = text: head (match "/nix/store/[a-z0-9]{32}-(.*)" text);
  package_name = package: (parseDrvName (store_name "${package}")).name;
  detector_in =
    stated_yield:
    head (value_in stated_yield "flavors.(flavor).session.account_services")
      .services.graphical_session;
  detector = detector_in yielded;
  presence_detector = detector_in (declared "presence");
  center_detector = detector_in (served center null);
  panel_detector = detector_in (served panel_center null);
  absence_detector = detector_in (served center "absence");
in
[
  {
    name = "a yubikey offers libykcs11 of yubico-piv-tool as its module of pkcs11";
    outcome = baseNameOf yielded.interface.pkcs11_module;
    expectation = "libykcs11.so";
  }
  {
    name = "a yubikey shows no notification of a touch where no user has notifications";
    outcome = detector.invocation.environment.YUBIKEY_TOUCH_DETECTOR_NOTIFY;
    expectation = "";
  }
  {
    name = "a yubikey shows a notification of a touch where a user has a center of notifications";
    outcome = center_detector.invocation.environment.YUBIKEY_TOUCH_DETECTOR_NOTIFY;
    expectation = "1";
  }
  {
    name = "a yubikey shows a notification of a touch where a panel serves the notifications";
    outcome = panel_detector.invocation.environment.YUBIKEY_TOUCH_DETECTOR_NOTIFY;
    expectation = "1";
  }
  {
    name = "a stated absence of notifications keeps a center of a user away from the detector";
    outcome = absence_detector.invocation.environment.YUBIKEY_TOUCH_DETECTOR_NOTIFY;
    expectation = "";
  }
  {
    name = "a stated presence of notifications reaches the touch detector";
    outcome =
      presence_detector.invocation.environment.YUBIKEY_TOUCH_DETECTOR_NOTIFY;
    expectation = "1";
  }
  {
    name = "a yubikey declares no settings of its own";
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
    name = "a yubikey hands the devices the rules of personalization and of the token readers";
    outcome = map package_name devices.rules.derivations;
    expectation = [
      "yubikey-personalization"
      "token-reader-udev-rules"
    ];
  }
  {
    name = "the touch detector of a yubikey is a service of the graphical session";
    outcome = detector.name;
    expectation = "yubikey_touch_detector";
  }
  {
    name = "the touch detector never uses the switch of libnotify, which it deprecates";
    outcome = detector.invocation.environment ? YUBIKEY_TOUCH_DETECTOR_LIBNOTIFY;
    expectation = false;
  }
  {
    name =
      "the touch detector never takes the socket of the agent of SSH, since a restart of that"
      + " agent would leave its proxy accepting no connection";
    outcome = detector.invocation.environment.YUBIKEY_TOUCH_DETECTOR_NOSSH;
    expectation = "1";
  }
  {
    name = "a yubikey hands the hierarchy the tools of the keys and leaves gnupg to the key agent";
    outcome = map package_name hierarchy.programs;
    expectation = [
      "python3.14-yubikey-manager"
      "yubikey-personalization"
      "yubikey-touch-detector"
      "yubioath-flutter"
      "yubico-piv-tool"
    ];
  }
]
