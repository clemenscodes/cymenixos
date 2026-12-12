{ cymenixos, ... }:
let
  inherit (cymenixos.packages) ccid;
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
  card_actions = [
    "org.debian.pcsc-lite.access_pcsc"
    "org.debian.pcsc-lite.access_card"
  ];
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
    interface.access = "shared_daemon";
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
        realizations = [
          {
            resource_name = "smart_card";
            actions = [ "use" ];
            action_identities = card_actions;
          }
        ];
      })
      (contribution ports.flavors.base.hierarchy {
        programs = [
          pcsclite
          ccid
        ];
        directories = [ { path = "/run/pcscd"; } ];
      })
    ];
  };
}
