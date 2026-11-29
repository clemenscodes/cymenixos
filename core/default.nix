let
  module_system = import ./module_system;
  authority = import ./authority {inherit module_system;};
  error = import ./error {inherit module_system;};
  authentication = import ./authentication {inherit module_system authority;};
  permission = import ./permission {inherit module_system authentication error;};
  account = import ./account {inherit module_system;};
  composition = import ./composition {inherit module_system authority account permission error;};
  process = import ./process {inherit module_system;};
  startup = import ./startup {inherit module_system authority process;};
  services = import ./services {inherit module_system authority process;};
  storage = import ./storage {inherit module_system authority;};
  identity = import ./identity {inherit module_system authority;};
  hardware = import ./hardware {inherit module_system authority;};
  generation = import ./generation {inherit module_system authority process startup services;};
  login = import ./login {inherit module_system;};
in {
  inherit module_system authority error authentication permission account composition process startup services storage identity hardware generation login;
}
