{core}: {
  domain,
  account_name,
  configuration,
}: let
  inherit (core) module_system permission;
  assembly = import ../assembly {inherit module_system;};
  value_errors = module_system.type.errors {
    type = domain.environment;
    value = configuration;
  };
  permission_errors = permission.errors {
    authorization = configuration.authorization or {};
    path = ["authorization"];
    inherit account_name;
  };
in
  if domain.declaration_errors != []
  then {errors = domain.declaration_errors;}
  else if value_errors != []
  then {errors = value_errors;}
  else if permission_errors != []
  then {errors = permission_errors;}
  else
    assembly {
      structure = domain.environment;
      inherit configuration;
    }
