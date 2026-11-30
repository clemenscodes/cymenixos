{ cost, type }:
let
  inherit (builtins) hasAttr;
  default_field =
    declaration:
    if hasAttr "default" declaration then
      { inherit (declaration) default; }
    else
      { };
  field =
    field_type: declaration:
    {
      type = field_type;
      cost = declaration.cost or cost.activation;
    }
    // default_field declaration;
  list_field = element: field (type.list element) { default = [ ]; };
  option_field = element: field (type.option element) { default = null; };
  structure_type = name: fields: {
    variant = "structure";
    inherit name fields;
    specifications = [ ];
  };
in
{
  __functor = _: structure_type;
  inherit field list_field option_field;
  specification =
    structure: specification:
    structure
    // {
      specifications = structure.specifications ++ [ specification ];
    };
}
