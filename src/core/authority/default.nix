{ module_system, error }:
let
  inherit (builtins)
    attrNames
    elem
    filter
    isAttrs
    isString
    ;
  machine_roots = [
    "system"
    "flavors"
  ];
  account_roots = [ "preferences" ];
  authority_key = "authority";
  admitted_keys = [ authority_key ] ++ account_roots;
  inherit (module_system.type) attribute_set_presence finding;
  account_authority_presence =
    authority:
    isAttrs authority
    && (authority.variant or null) == "authority"
    && (authority.name or null) == "account";
  authority_finding =
    authority:
    let
      authority_name = authority.name or null;
    in
    if !(isAttrs authority) then
      "no authority"
    else if isString authority_name then
      "the authority ${authority_name}"
    else
      "the authority without a name";
  shape_error =
    path: expectation: value:
    error.mismatch.type {
      inherit path expectation;
      finding = finding value;
    };
  account_errors =
    configuration:
    let
      inherit (configuration) authority;
      account_name = authority.account_name or null;
      key_absence = key: !(elem key admitted_keys);
      excluded_keys = filter key_absence (attrNames configuration);
      key_error =
        key:
        error.key_exclusion {
          path = [ key ];
          keys = admitted_keys;
        };
      key_errors = map key_error excluded_keys;
      preferences = configuration.preferences or { };
      foreign_presence = name: name != account_name;
      foreign_names = filter foreign_presence (attrNames preferences);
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
      account_name_error = shape_error [
        authority_key
        "account_name"
      ] "the name of an account" account_name;
      preference_error = shape_error [
        "preferences"
      ] "the preferences by the names of accounts" preferences;
    in
    if !(isString account_name) then
      [ account_name_error ]
    else if !(attribute_set_presence preferences) then
      key_errors ++ [ preference_error ]
    else
      key_errors ++ entry_errors;
  configuration_errors =
    configuration:
    let
      authority = configuration.${authority_key} or null;
      authority_error = error.mismatch.type {
        path = [ authority_key ];
        expectation = "the authority of an account";
        finding = authority_finding authority;
      };
      configuration_error =
        shape_error [ ] "a configuration of an account"
          configuration;
    in
    if !(attribute_set_presence configuration) then
      [ configuration_error ]
    else if account_authority_presence authority then
      account_errors configuration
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
