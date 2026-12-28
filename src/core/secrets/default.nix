{ module_system }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    filter
    head
    length
    ;
  inherit (module_system) error structure type;
  inherit (structure) field;
  secret = type.file;
  offer = structure "secret offer" {
    name = field type.text { };
    source = field secret { };
    owner = field (type.option type.text) { default = null; };
    provision_path = field (type.option type.text) { default = null; };
  };
  publication = structure "secret publication" {
    directory = field type.text { };
    account_directory = field type.text { };
    claim = field type.opaque { };
    decryption = field type.text { };
  };
  published_path =
    publication: stated:
    if stated.owner == null then
      "${publication.directory}/${stated.name}"
    else
      "${publication.account_directory}/${stated.owner}/${stated.name}";
  reading =
    {
      publications,
      path,
      name,
      source,
      owner ? null,
    }:
    let
      stated = {
        inherit name source owner;
      };
      claimant_presence = adapter_name: publications.${adapter_name}.claim source;
      claimants = filter claimant_presence (attrNames publications);
      claimant_count = length claimants;
      claimant_text = concatStringsSep ", " claimants;
      absence_error = error.mismatch.type {
        inherit path;
        expectation = "a secret that a selected adapter of the secrets claims";
        finding = "a secret that no selected adapter of the secrets claims";
      };
      excess_error = error.mismatch.type {
        inherit path;
        expectation = "a secret that exactly one adapter of the secrets claims";
        finding = "a secret that the adapters ${claimant_text} claim";
      };
      claim_errors =
        if claimant_count == 0 then
          [ absence_error ]
        else if claimant_count > 1 then
          [ excess_error ]
        else
          [ ];
      claimant = publications.${head claimants};
    in
    {
      offer = stated;
      errors = claim_errors;
      path = if claimant_count == 1 then published_path claimant stated else "";
      decryption = if claimant_count == 1 then claimant.decryption else "";
    };
in
{
  structures = { inherit secret offer publication; };
  inherit reading;
}
