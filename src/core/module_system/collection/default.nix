let
  default_interface =
    collection: setting_name:
    let
      entry_name = collection.settings.${setting_name};
    in
    if collection == null || entry_name == null then
      null
    else
      collection.interfaces.${entry_name};
in
{
  inherit default_interface;
}
