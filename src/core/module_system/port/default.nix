{
  cardinality,
  presence,
  structure,
}:
declaration:
let
  stated_reception = declaration.reception or null;
  reception =
    if stated_reception == null then
      null
    else
      {
        inherit (stated_reception) structure;
        presence = stated_reception.presence or presence.option;
      };
in
{
  module_system_variant = "port";
  inherit (declaration) adapter_cost adapters;
  presence =
    if declaration.adapters == cardinality.required then
      presence.requirement
    else
      presence.option;
  entry = declaration.adapters.entry_name;
  settings = declaration.settings or (structure "port" { });
  collection = declaration.collection or (structure "collection" { });
  interface = declaration.interface or (structure "interface" { });
  dependencies = declaration.dependencies or { };
  inherit reception;
  markers = declaration.markers or [ ];
  admission = declaration.admission or null;
  binding = declaration.binding or null;
}
