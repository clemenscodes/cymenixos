{ core }:
let
  inherit (builtins) foldl';
  inherit (core.module_system) structure type;
  inherit (structure) field list_field specification;
  concepts = core.security.structures.authentication;
  module = structure "authentication module" {
    path = field type.text { };
    arguments = list_field type.text;
  };
  modules = {
    modules = field (type.map module) { };
  };
  extension =
    name: concept:
    let
      plain_structure = structure name (concept.fields // modules);
    in
    foldl' specification plain_structure concept.specifications;
  factor = extension "authentication factor" concepts.factor;
  participant = extension "authentication participant" concepts.participant;
  work = structure "authentication work" (
    concepts.work.fields
    // {
      factors = list_field factor;
      participants = list_field participant;
    }
  );
in
{
  authentication = {
    inherit
      module
      factor
      participant
      work
      ;
  };
}
