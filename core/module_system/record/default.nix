{type}: let
  text_record = value: builtins.toJSON (builtins.unsafeDiscardStringContext value);
  compositions = {
    text = item: _: text_record item.value;
    integer = item: _: toString item.value;
    boolean = item: _:
      if item.value
      then "true"
      else "false";
    derivation = item: _: text_record item.value.outPath;
    enumeration = item: _: text_record item.value;
    list = _: child_records: "[${builtins.concatStringsSep "," child_records}]";
    map = item: child_records: "{${builtins.concatStringsSep "," (builtins.genList (index: "${text_record (builtins.elemAt (builtins.attrNames item.value) index)}:${builtins.elemAt child_records index}") (builtins.length child_records))}}";
    option = item: child_records:
      if item.value == null
      then "none"
      else "some(${builtins.head child_records})";
    structure = item: child_records: let
      names = builtins.filter (name: builtins.hasAttr name item.type.fields) (builtins.attrNames item.value);
      entries = builtins.genList (index: {
        name = builtins.elemAt names index;
        record = builtins.elemAt child_records index;
      }) (builtins.length names);
      significant_entries = builtins.filter (entry: !(builtins.hasAttr "default" item.type.fields.${entry.name}) || item.value.${entry.name} != item.type.fields.${entry.name}.default) entries;
    in "${text_record item.type.name}{${builtins.concatStringsSep "," (map (entry: "${text_record entry.name}:${entry.record}") significant_entries)}}";
    adapter = item: child_records: "${text_record "${item.value.adapter.port.name}/${item.value.adapter.name}"}(${builtins.head child_records})";
  };
  record_text = type.composition compositions;
in {
  text = record_text;
  digest = arguments: builtins.hashString "sha256" (builtins.unsafeDiscardStringContext (record_text arguments));
}
