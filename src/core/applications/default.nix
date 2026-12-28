{ module_system }:
let
  inherit (builtins) substring;
  inherit (module_system) dependency structure type;
  inherit (structure) field list_field;
  application = structure "application" {
    command = field type.text { };
    media_types = list_field type.text;
  };
  aliases = field (type.map type.text) { default = { }; };
  interface = structure "application interface" {
    application = field application { };
    inherit aliases;
  };
  tool_interface = structure "tool interface" (
    interface.fields
    // {
      default_selection = field type.boolean { default = false; };
    }
  );
  sockets = structure "application sockets" {
    local_path = field type.text { };
    forwarding_directory = field type.text { };
  };
  forwardings = structure "application forwardings" {
    origins = list_field type.text;
  };
  role = location: { inherit (location) name path; };
  roles = dependencies: map role (dependency.locations dependencies);
  absolute_path =
    home: path: if substring 0 1 path == "/" then path else "${home}/${path}";
in
{
  structures = {
    inherit
      aliases
      application
      interface
      tool_interface
      sockets
      forwardings
      ;
  };
  inherit roles absolute_path;
}
