{
  error,
  record,
}: {
  name,
  member,
  collection,
}: {
  inherit name;
  errors = {
    type,
    value,
    path,
  }: let
    member_type = type.fields.${member}.type;
    element_type =
      if member_type.variant == "option"
      then member_type.element
      else member_type;
    member_value = value.${member} or null;
    collection_values = value.${collection} or [];
    collection_digests = map (entry:
      record.digest {
        type = element_type;
        value = entry;
      })
    collection_values;
  in
    if
      member_value
      == null
      || builtins.elem (record.digest {
        type = element_type;
        value = member_value;
      })
      collection_digests
    then []
    else [
      (error.membership_absence {
        path = path ++ [member];
        collection_name = collection;
      })
    ];
}
