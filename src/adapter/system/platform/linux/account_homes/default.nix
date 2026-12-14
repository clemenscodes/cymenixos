let
  inherit (builtins)
    filter
    groupBy
    hasAttr
    mapAttrs
    ;
  offer_values = import ../offer_values;
  account_presence = offer: hasAttr "user" offer.entry_names;
  account_name = offer: offer.entry_names.user;
  account_values = _: offer_values;
in
offers:
mapAttrs account_values (groupBy account_name (filter account_presence offers))
