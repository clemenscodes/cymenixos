{ cymenixos, ... }:
let
  inherit (cymenixos.packages)
    ccid
    coreutils
    writeShellApplication
    ;
  pcsclite = cymenixos.packages.pcscliteWithPolkit;
  inherit (cymenixos)
    adapter
    ports
    process
    ;
  daemon_environment.PCSCLITE_HP_DROPDIR = "${ccid}/pcsc/drivers";
  daemon_invocation = process.invocation "${pcsclite}/bin/pcscd" [
    "--foreground"
  ];
  standalone_server = writeShellApplication {
    name = "card-server";
    runtimeInputs = [ coreutils ];
    text = ''
      if [ -S /run/pcscd/pcscd.comm ]; then
        exit 0
      fi
      mkdir --parents /run/pcscd
      export PCSCLITE_HP_DROPDIR="${ccid}/pcsc/drivers"
      exec "${pcsclite}/bin/pcscd" --foreground --disable-polkit
    '';
  };
  card_actions = [
    "org.debian.pcsc-lite.access_pcsc"
    "org.debian.pcsc-lite.access_card"
  ];
in
adapter {
  port = ports.flavors.security.tokens.smart_card;
  name = "pcscd";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "services"
    "authorization"
    "root"
  ];
  required_realizations = [
    "authorization"
    "root"
  ];
  implementation = _: {
    interface = {
      access = "shared_daemon";
      standalone_server = "${standalone_server}/bin/card-server";
    };
    interface.realization = {
      services = [
        {
          services = [
            {
              name = "pcscd";
              log.name = "pcscd";
              invocation = daemon_invocation // {
                environment = daemon_environment;
              };
            }
          ];
        }
      ];
      authorization = [
        {
          providers = [ pcsclite ];
          realizations = [
            {
              resource_name = "smart_card";
              actions = [ "use" ];
              action_identities = card_actions;
            }
          ];
        }
      ];
      root = [
        {
          programs = [
            pcsclite
            ccid
          ];
          directories = [ { path = "/run/pcscd"; } ];
        }
      ];
    };
  };
}
