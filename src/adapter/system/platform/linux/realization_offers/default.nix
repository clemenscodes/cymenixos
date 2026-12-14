{ core }:
{
  outcome,
  channel,
  structure,
  entries ? { },
}:
let
  inherit (builtins)
    attrValues
    concatLists
    concatMap
    elemAt
    filter
    genList
    hasAttr
    head
    isAttrs
    isList
    length
    mapAttrs
    ;
  inherit (core.module_system) filling type;
  value_errors =
    arguments:
    let
      type_errors = type.errors arguments;
    in
    if type_errors == [ ] then type.specification_errors arguments else type_errors;
  instance_offers =
    text: instance:
    let
      realization = outcome.realizations.${text};
      channel_value =
        if realization == null then [ ] else realization.${channel} or [ ];
      addressed_presence = isAttrs channel_value && hasAttr "entries" channel_value;
      entry_values = map (name: channel_value.entries.${name} or null) (
        attrValues entries
      );
      present_values = filter (value: value != null) entry_values;
      entry_value = if present_values == [ ] then [ ] else head present_values;
      stated_value = if addressed_presence then entry_value else channel_value;
      offered_values = if isList stated_value then stated_value else [ stated_value ];
      offer =
        index:
        let
          value = elemAt offered_values index;
          arguments = {
            type = structure;
            inherit value;
          };
          errors = value_errors (
            arguments
            // {
              path = instance.path ++ [
                "realization"
                channel
                index
              ];
            }
          );
        in
        {
          inherit (instance) path entry_names;
          inherit errors;
          value = if errors == [ ] then filling arguments else value;
        };
    in
    genList offer (length offered_values);
  offers = concatLists (attrValues (mapAttrs instance_offers outcome.instances));
  record = offer: {
    inherit (offer) path entry_names value;
  };
in
{
  records = map record offers;
  errors = concatMap (offer: offer.errors) offers;
}
