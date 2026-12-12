{ core }:
let
  services = import ./services { inherit core; };
in
{
  generation = import ./generation { inherit core; };
  login = import ./login { inherit core; };
  secrets = import ./secrets { inherit core; };
  inherit services;
  applications = import ./applications { inherit core; };
  permission = import ./permission { inherit core services; };
  security = import ./security { inherit core; };
}
