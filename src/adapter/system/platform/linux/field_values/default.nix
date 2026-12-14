let
  inherit (builtins) concatMap foldl';
  field_value = set: name: if set == null then null else set.${name} or null;
  field_list =
    path: value:
    let
      field = foldl' field_value value path;
    in
    if field == null then [ ] else field;
in
path: values: concatMap (field_list path) values
