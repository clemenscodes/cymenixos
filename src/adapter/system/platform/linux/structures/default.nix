{ core }:
let
  generation = import ./generation { inherit core; };
  services = import ./services { inherit core; };
  permission = import ./permission { inherit core services; };
  security = import ./security { inherit core; };
  shell = import ./shell { inherit core; };
  desktop = import ./desktop { inherit core; };
  kernel = import ./kernel { inherit core; };
  boot = import ./boot { inherit core; };
  applications = import ./applications { inherit core; };
  secrets = import ./secrets { inherit core; };
  storage = import ./storage { inherit core; };
in
{
  inherit
    generation
    services
    permission
    security
    shell
    desktop
    kernel
    boot
    applications
    secrets
    storage
    ;
  channels = import ./channels {
    inherit
      core
      applications
      generation
      services
      permission
      security
      shell
      desktop
      secrets
      storage
      ;
  };
}
