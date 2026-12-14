let
  module_system = import ./module_system;
  error = import ./error { inherit module_system; };
  authority = import ./authority { inherit module_system error; };
  authentication = import ./authentication { inherit module_system error; };
  process = import ./process { inherit module_system; };
  services = import ./services { inherit module_system process error; };
  permission = import ./permission {
    inherit module_system authentication error;
  };
  composition = import ./composition {
    inherit module_system authority error;
  };
  startup = import ./startup { inherit module_system process; };
  storage = import ./storage { inherit module_system error startup; };
  generation = import ./generation { inherit module_system process; };
  login = import ./login { inherit module_system; };
  security = import ./security { inherit module_system error; };
  network = import ./network { inherit module_system secrets; };
  applications = import ./applications { inherit module_system; };
  secrets = import ./secrets { inherit module_system; };
  appearance = import ./appearance { inherit module_system; };
  desktop = import ./desktop { inherit module_system process; };
  region = import ./region { inherit module_system; };
  input = import ./input { inherit module_system; };
  concern = import ./concern { inherit module_system error; };
in
{
  inherit
    module_system
    authority
    error
    authentication
    permission
    composition
    process
    startup
    services
    storage
    generation
    login
    security
    network
    secrets
    applications
    appearance
    desktop
    region
    input
    concern
    ;
}
