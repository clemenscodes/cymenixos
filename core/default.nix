let
  module_system = import ./module_system;
  authority = import ./authority {inherit module_system;};
  error = import ./error {inherit module_system;};
  authentication = import ./authentication {inherit module_system authority;};
  permission = import ./permission {inherit module_system authentication error;};
  account = import ./account {inherit module_system;};
in {
  inherit module_system authority error authentication permission account;
}
