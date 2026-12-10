{ cymenixos, ... }:
let
  inherit (cymenixos.packages)
    fetchurl
    gnupg
    linkFarm
    yubico-piv-tool
    yubikey-manager
    yubikey-personalization
    yubikey-touch-detector
    yubioath-flutter
    ;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    ;
  debian_revision = "01898735a015541e3ffb43c7245ac1e612f40836";
  debian_project = "https://salsa.debian.org/debian/gnupg2";
  debian_repository = "${debian_project}/-/raw/${debian_revision}";
  scdaemon_rules = linkFarm "scdaemon-udev-rules" [
    {
      name = "lib/udev/rules.d/60-scdaemon.rules";
      path = fetchurl {
        url = "${debian_repository}/debian/scdaemon.udev";
        sha256 = "08v0vp6950bz7galvc92zdss89y9vcwbinmbfcdldy8x72w6rqr3";
      };
    }
  ];
  detector_program = "${yubikey-touch-detector}/bin/yubikey-touch-detector";
  detector_invocation = process.invocation detector_program [ ] // {
    environment = {
      YUBIKEY_TOUCH_DETECTOR_LIBNOTIFY = "1";
      YUBIKEY_TOUCH_DETECTOR_NOSOCKET = "";
      YUBIKEY_TOUCH_DETECTOR_NOSSH = "1";
      YUBIKEY_TOUCH_DETECTOR_VERBOSE = "";
    };
  };
in
adapter {
  port = ports.flavors.security.tokens.hardware_token;
  name = "yubikey";
  receivers = [
    ports.flavors.hardware.devices
    ports.flavors.session.account_services
    ports.flavors.base.hierarchy
  ];
  implementation = _: {
    contributions = [
      (contribution ports.flavors.hardware.devices {
        rules.derivations = [
          yubikey-personalization
          scdaemon_rules
        ];
      })
      (contribution ports.flavors.session.account_services {
        services.graphical_session = [
          {
            name = "yubikey_touch_detector";
            invocation = detector_invocation;
          }
        ];
      })
      (contribution ports.flavors.base.hierarchy {
        programs = [
          yubikey-manager
          yubikey-personalization
          yubikey-touch-detector
          yubioath-flutter
          yubico-piv-tool
          gnupg
        ];
      })
    ];
  };
}
