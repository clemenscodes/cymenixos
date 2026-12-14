{ core }:
let
  inherit (core.module_system) structure type;
  inherit (structure) field;
  inherit (core.storage.structures) persisted_directory persisted_file;
  mode_field = field type.text { default = "0755"; };
  file_directory = structure "persisted file directory" { mode = mode_field; };
in
{
  persisted_directory = structure "persisted directory" (
    persisted_directory.fields // { mode = mode_field; }
  );
  persisted_file = structure "persisted file" (
    persisted_file.fields
    // {
      directory = field file_directory { default = { }; };
    }
  );
}
