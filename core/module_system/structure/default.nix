{
  error,
  cost,
}: let
  structure_value = openness: name: fields: {
    variant = "structure";
    inherit name openness fields;
    declaration_errors = [];
    specifications = [];
  };
  extension = structure: fields: let
    names = builtins.attrNames fields;
    closure_errors =
      if structure.openness == "open"
      then []
      else
        map (field_name:
          error.structure_closure {
            structure_name = structure.name;
            inherit field_name;
          })
        names;
    collision_errors = map (field_name:
      error.field_collision {
        structure_name = structure.name;
        inherit field_name;
      })
    (builtins.filter (name: builtins.hasAttr name structure.fields) names);
    absence_errors = map (field_name:
      error.default_absence {
        structure_name = structure.name;
        inherit field_name;
      })
    (builtins.filter (name: !(builtins.hasAttr "default" fields.${name})) names);
  in
    structure
    // {
      fields = structure.fields // fields;
      declaration_errors = structure.declaration_errors ++ closure_errors ++ collision_errors ++ absence_errors;
    };
in {
  closed = structure_value "closed";
  open = structure_value "open";
  field = type: declaration:
    {
      inherit type;
      cost = declaration.cost or cost.activation;
    }
    // (
      if builtins.hasAttr "default" declaration
      then {inherit (declaration) default;}
      else {}
    );
  specification = structure: specification: structure // {specifications = structure.specifications ++ [specification];};
  inherit extension;
}
