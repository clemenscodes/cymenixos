{ filling, type }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    elemAt
    filter
    genList
    hasAttr
    hashString
    length
    toJSON
    unsafeDiscardStringContext
    ;
  text_record = value: toJSON (unsafeDiscardStringContext value);
  comma_text = concatStringsSep ",";
  leaf_record = item: _: text_record item.value;
  map_record =
    item: child_records:
    let
      names = attrNames item.value;
      entry_name = index: text_record (elemAt names index);
      entry_record = index: "${entry_name index}:${elemAt child_records index}";
    in
    "{${comma_text (genList entry_record (length child_records))}}";
  filled_default =
    field:
    filling {
      inherit (field) type;
      value = field.default;
    };
  structure_record =
    item: child_records:
    let
      inherit (item.type) fields;
      names = type.child_names item;
      indexed_entry = index: {
        name = elemAt names index;
        record = elemAt child_records index;
      };
      entries = genList indexed_entry (length names);
      significance =
        entry:
        let
          field = fields.${entry.name};
          default_value = filled_default field;
        in
        !(hasAttr "default" field) || item.value.${entry.name} != default_value;
      significant_entries = filter significance entries;
      entry_text = entry: "${text_record entry.name}:${entry.record}";
      entry_texts = comma_text (map entry_text significant_entries);
    in
    "${text_record item.type.name}{${entry_texts}}";
  compositions = {
    text = leaf_record;
    integer = item: _: toString item.value;
    boolean = item: _: if item.value then "true" else "false";
    derivation = item: _: text_record item.value.outPath;
    file = item: _: text_record "${item.value}";
    enumeration = leaf_record;
    entry = leaf_record;
    selection = leaf_record;
    port = item: _: text_record item.value.key;
    list = _: child_records: "[${comma_text child_records}]";
    map = map_record;
    option =
      item: child_records:
      if item.value == null then "none" else "some(${elemAt child_records 0})";
    structure = structure_record;
  };
  record_text =
    arguments:
    let
      filled_value = filling arguments;
    in
    type.composition compositions (arguments // { value = filled_value; });
  digest =
    arguments:
    let
      text = unsafeDiscardStringContext (record_text arguments);
    in
    hashString "sha256" text;
in
{
  text = record_text;
  inherit digest;
}
