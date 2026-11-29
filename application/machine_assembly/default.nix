{core}: {
  domain,
  configuration,
}: let
  inherit (core) error module_system permission;
  assembly = import ../assembly {inherit module_system;};
  value_errors = module_system.type.errors {
    type = domain.machine;
    value = configuration;
  };
  accounts = configuration.accounts or {};
  declared_environments = builtins.filter (account_name: (accounts.${account_name}.environment or null) != null) (builtins.attrNames accounts);
  permission_errors =
    permission.errors {
      authorization = configuration.authorization or {};
      path = ["authorization"];
    }
    ++ builtins.concatMap (account_name:
      permission.errors {
        authorization = accounts.${account_name}.environment.authorization or {};
        path = ["accounts" account_name "environment" "authorization"];
        inherit account_name;
      })
    declared_environments;
  machine_configuration = configuration // {accounts = builtins.mapAttrs (_: account_value: builtins.removeAttrs account_value ["environment"]) accounts;};
  machine_outcome = assembly {
    structure = domain.machine;
    configuration = machine_configuration;
  };
  environment_outcomes = builtins.listToAttrs (map (account_name: {
      name = account_name;
      value = assembly {
        structure = domain.environment;
        configuration = accounts.${account_name}.environment;
      };
    })
    declared_environments);
  environment_errors = builtins.concatMap (account_name: map (error.prefixed_error ["accounts" account_name "environment"]) environment_outcomes.${account_name}.errors) declared_environments;
in
  if domain.declaration_errors != []
  then {errors = domain.declaration_errors;}
  else if value_errors != []
  then {errors = value_errors;}
  else if permission_errors != []
  then {errors = permission_errors;}
  else if machine_outcome.errors != []
  then {inherit (machine_outcome) errors;}
  else if environment_errors != []
  then {errors = environment_errors;}
  else {
    errors = [];
    machine = machine_outcome;
    environments = environment_outcomes;
  }
