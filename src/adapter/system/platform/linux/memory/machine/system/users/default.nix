{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.users {
  adapter = "account_database";
  accounts.owner = { };
}
