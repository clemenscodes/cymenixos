{
  callPackage,
  lib,
  machine_value,
  realization_offers,
  channels,
  paths,
}:
{ configuration }:
let
  inherit (builtins)
    attrNames
    concatMap
    filter
    isAttrs
    listToAttrs
    substring
    stringLength
    ;
  inherit (lib)
    genAttrs
    nameValuePair
    recursiveUpdate
    unique
    ;
  inherit (paths) secrets;
  placeholder_directory = "/run/cymenixos/emulation";
  placeholder_replacements = {
    age = {
      identity_file = placeholder_directory;
      directory = placeholder_directory;
    };
    sops = {
      identity_file = placeholder_directory;
      document = placeholder_directory;
    };
  };
  declared_machine = machine_value (
    replaced_configuration placeholder_replacements configuration
  );
  flavor_records =
    channel: flavor:
    (realization_offers {
      inherit (declared_machine) outcome;
      inherit channel;
      structure = channels.${channel};
      entries = { inherit flavor; };
    }).records;
  records =
    channel: concatMap (flavor_records channel) declared_machine.flavor_order;
  offer_list = record: record.value.secrets or [ ];
  account_offer = record: stated: stated // { owner = record.entry_names.user; };
  account_offers = record: map (account_offer record) (offer_list record);
  offers = unique (
    concatMap offer_list (records "secrets")
    ++ concatMap account_offers (records "home")
  );
  offer_key =
    stated:
    if (stated.owner or null) == null then
      stated.name
    else
      "${secrets.account_directory}/${stated.owner}/${stated.name}";
  provision_presence = stated: (stated.provision_path or null) != null;
  placement_presence = stated: !(provision_presence stated);
  key_record = stated: {
    key = offer_key stated;
    inherit (stated) name;
  };
  test_values = callPackage ./test_values {
    keys = unique (map key_record offers);
  };
  mode_text =
    stated:
    let
      mode = stated.mode or "0400";
    in
    substring 1 (stringLength mode - 1) mode;
  placed_record =
    stated:
    let
      key = offer_key stated;
    in
    {
      path = "${secrets.directory}/${key}";
      owner = if (stated.owner or null) == null then "root" else stated.owner;
      mode = mode_text stated;
      plain = "${test_values}/plain/${key}";
    };
  provided_record = stated: {
    path = stated.provision_path;
    mode = mode_text stated;
  };
  identity_file = "${test_values}/identity.txt";
  test_replacements = {
    age = {
      inherit identity_file;
      directory = "${test_values}/encrypted";
    };
    sops = {
      inherit identity_file;
      document = "${test_values}/document.yaml";
    };
  };
  flavor_override =
    replacements: flavors: name:
    let
      selection = flavors.${name}.security.secrets.adapter or [ ];
      adapter_names = filter (adapter_name: replacements ? ${adapter_name}) selection;
      adapter_replacement = adapter_name: {
        replacement = replacements.${adapter_name};
      };
    in
    nameValuePair name {
      security.secrets.adapters = genAttrs adapter_names adapter_replacement;
    };
  replaced_configuration =
    replacements: stated_configuration:
    let
      flavors = stated_configuration.flavors or { };
      secrets_presence =
        name:
        isAttrs flavors.${name} && isAttrs (flavors.${name}.security.secrets or null);
      flavor_names = filter secrets_presence (attrNames flavors);
      overrides.flavors = listToAttrs (
        map (flavor_override replacements flavors) flavor_names
      );
    in
    recursiveUpdate stated_configuration overrides;
  replacement = replaced_configuration test_replacements;
in
{
  inherit replacement;
  configuration = replacement configuration;
  secrets = {
    placed = map placed_record (filter placement_presence offers);
    provided = map provided_record (filter provision_presence offers);
  };
}
