let
  inherit (builtins)
    isAttrs
    isFunction
    isList
    map
    mapAttrs
    ;
  derivation_presence = value: isAttrs value && value ? drvPath;
  printable_value =
    value:
    if derivation_presence value then
      value.name
    else if isFunction value then
      "a function"
    else if isList value then
      map printable_value value
    else if isAttrs value then
      mapAttrs printable_entry value
    else
      value;
  printable_entry = _: printable_value;
in
printable_value
