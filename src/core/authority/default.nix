{ module_system, error }:
let
  inherit (builtins)
    attrNames
    elem
    filter
    isAttrs
    ;
  machine_roots = [
    "system"
    "flavors"
  ];
  account_roots = [ "preferences" ];
  authority_key = "authority";
  admitted_keys = [ authority_key ] ++ account_roots;
  account_authority_presence =
    authority:
    isAttrs authority
    && (authority.variant or null) == "authority"
    && (authority.name or null) == "account";
  authority_finding =
    authority:
    if isAttrs authority then
      "the authority ${authority.name or "without a name"}"
    else
      "no authority";
  configuration_errors =
    configuration:
    let
      authority = configuration.${authority_key} or null;
      authority_error = error.mismatch.type {
        path = [ authority_key ];
        expectation = "the authority of an account";
        finding = authority_finding authority;
      };
      key_absence = key: !(elem key admitted_keys);
      excluded_keys = filter key_absence (attrNames configuration);
      key_error =
        key:
        error.key_exclusion {
          path = [ key ];
          keys = admitted_keys;
        };
      key_errors = map key_error excluded_keys;
      inherit (authority) account_name;
      entry_names = attrNames (configuration.preferences or { });
      foreign_presence = name: name != account_name;
      foreign_names = filter foreign_presence entry_names;
      entry_error =
        name:
        error.mismatch.account {
          path = [
            "preferences"
            name
          ];
          inherit account_name;
        };
      entry_errors = map entry_error foreign_names;
    in
    if account_authority_presence authority then
      key_errors ++ entry_errors
    else
      [ authority_error ];
in
{
  machine_marker = module_system.marker "authority.machine";
  account_marker = module_system.marker "authority.account";
  inherit machine_roots account_roots configuration_errors;
  machine = {
    variant = "authority";
    name = "machine";
  };
  account = account_name: {
    variant = "authority";
    name = "account";
    inherit account_name;
  };
}
