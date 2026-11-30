let
  inherit (builtins) concatMap foldl';
  contribution_value = receiver: value: {
    module_system_variant = "contribution";
    inherit receiver value;
  };
  field_value = set: name: if set == null then null else set.${name} or null;
  values =
    path: contributions:
    let
      field_values =
        contribution:
        let
          value = foldl' field_value contribution path;
        in
        if value == null then [ ] else value;
    in
    concatMap field_values contributions;
in
{
  __functor = _: contribution_value;
  addressed_contribution =
    receiver: address: value:
    contribution_value receiver value // { inherit address; };
  inherit values;
}
