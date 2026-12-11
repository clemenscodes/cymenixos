{ cymenixos, ... }:
let
  inherit (cymenixos.packages) ccid writeText;
  pcsclite = cymenixos.packages.pcscliteWithPolkit;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    ;
  daemon_environment.PCSCLITE_HP_DROPDIR = "${ccid}/pcsc/drivers";
  daemon_invocation = process.invocation "${pcsclite}/bin/pcscd" [
    "--foreground"
  ];
  card_daemon_configuration = writeText "scdaemon.conf" ''
    disable-ccid
    pcsc-shared
  '';
in
adapter {
  port = ports.flavors.security.tokens.smart_card;
  name = "pcscd";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.security.authorization
    ports.flavors.base.hierarchy
  ];
  implementation = _: {
    contributions = [
      (contribution ports.flavors.startup.init {
        services = [
          {
            name = "pcscd";
            log.name = "pcscd";
            invocation = daemon_invocation // {
              environment = daemon_environment;
            };
          }
        ];
      })
      (contribution ports.flavors.security.authorization {
        providers = [ pcsclite ];
      })
      (contribution ports.flavors.base.hierarchy {
        programs = [
          pcsclite
          ccid
        ];
        directories = [ { path = "/run/pcscd"; } ];
        configuration_files = [
          {
            path = "/etc/gnupg/scdaemon.conf";
            source = "${card_daemon_configuration}";
          }
        ];
      })
    ];
  };
}
