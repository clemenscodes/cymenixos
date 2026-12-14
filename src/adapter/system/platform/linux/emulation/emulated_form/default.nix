{
  lib,
  machine_value,
  realization_offers,
  channels,
}:
configuration:
let
  inherit (builtins)
    any
    concatMap
    filter
    head
    length
    ;
  inherit (lib)
    init
    last
    recursiveUpdate
    unique
    updateManyAttrsByPath
    ;
  machine = machine_value configuration;
  flavor_records =
    flavor:
    (realization_offers {
      inherit (machine) outcome;
      channel = "emulation";
      structure = channels.emulation;
      entries = { inherit flavor; };
    }).records;
  record_form = record: {
    inherit (record) path;
    inherit (record.value)
      settings
      removal
      passphrase_prompts
      refusal_reports
      firmware_image
      refusal
      rescue
      ;
  };
  forms = unique (
    map record_form (concatMap flavor_records machine.flavor_order)
  );
  removal_presence = stated: stated.removal;
  setting_presence = stated: !stated.removal;
  refused_settings =
    stated: if stated.refusal == null then { } else stated.refusal.settings;
  setting_update = refusal: stated: {
    inherit (stated) path;
    update =
      node:
      recursiveUpdate (recursiveUpdate node stated.settings) (
        if refusal then refused_settings stated else { }
      );
  };
  removal_update = stated: {
    path = init stated.path;
    update = parent: removeAttrs parent [ (last stated.path) ];
  };
  emulated_configuration =
    { refusal }:
    updateManyAttrsByPath (
      map (setting_update refusal) (filter setting_presence forms)
      ++ map removal_update (filter removal_presence forms)
    ) configuration;
  first_value =
    values:
    let
      stated_values = filter (value: value != null) values;
    in
    if length stated_values == 0 then null else head stated_values;
  form_values = name: map (stated: stated.${name}) forms;
in
{
  configuration = emulated_configuration;
  passphrase_prompts = unique (
    concatMap (stated: stated.passphrase_prompts) forms
  );
  refusal_reports = unique (concatMap (stated: stated.refusal_reports) forms);
  firmware_image = first_value (form_values "firmware_image");
  rescue = first_value (form_values "rescue");
  refusal_presence = any (stated: stated.refusal != null) forms;
}
