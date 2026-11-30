{ core, lib }:
{
  sources,
  arguments,
  roots,
}:
let
  inherit (builtins)
    any
    attrNames
    concatMap
    elem
    filter
    genericClosure
    head
    isAttrs
    length
    pathExists
    readDir
    readFileType
    ;
  inherit (lib) unique;
  inherit (core.module_system) error table;
  inherit (table) identity item_key;
  exclusions = [
    "foreign_code"
    "tests"
  ];
  inherit (core.module_system.tree) identifier;
  declaration_collision = error.collision.declaration;
  location = source: path: source + "/${identifier path}";
  directory_presence =
    source: path:
    let
      place = location source path;
    in
    pathExists place && readFileType place == "directory";
  source_presence = path: source: directory_presence source path;
  present_sources = path: filter (source_presence path) sources;
  declaration_presence =
    path: source: pathExists (location source path + "/default.nix");
  declaration_sources =
    path: filter (declaration_presence path) (present_sources path);
  source_subdirectories =
    path: source:
    let
      listing = readDir (location source path);
      walked_directory_presence =
        name: listing.${name} == "directory" && !(elem name exclusions);
    in
    filter walked_directory_presence (attrNames listing);
  subdirectory_names =
    path:
    let
      path_sources = present_sources path;
      subdirectories = concatMap (source_subdirectories path) path_sources;
    in
    unique subdirectories;
  declaration_arguments = arguments // {
    inherit (tree) ports;
  };
  declaration =
    path:
    let
      stated_sources = declaration_sources path;
    in
    if stated_sources == [ ] then
      null
    else
      import (location (head stated_sources) path) declaration_arguments;
  walk_entrance_presence =
    value:
    value == null
    || (isAttrs value && (value.module_system_variant or null) == "port");
  child_item =
    parent: name:
    let
      path = parent.path ++ [ name ];
      value = declaration path;
    in
    {
      key = identifier path;
      inherit path;
      declaration = value;
      names = if walk_entrance_presence value then subdirectory_names path else [ ];
    };
  root_presence =
    name:
    let
      source_root_presence = source: directory_presence source [ name ];
    in
    any source_root_presence sources;
  child_items = parent: map (child_item parent) parent.names;
  items = genericClosure {
    startSet = [
      {
        key = "";
        path = [ ];
        declaration = null;
        names = filter root_presence roots;
      }
    ];
    operator = child_items;
  };
  child_directories =
    item:
    let
      child_directory = name: directories.${identifier (item.path ++ [ name ])};
    in
    table identity child_directory item.names;
  directory_value = item: {
    inherit (item) declaration;
    children = child_directories item;
  };
  directories = table item_key directory_value items;
  collision_presence =
    item: item.path != [ ] && length (declaration_sources item.path) > 1;
  collision_error = item: declaration_collision { directory = item.path; };
  collision_errors = map collision_error (filter collision_presence items);
  tree = core.module_system.tree directories."";
in
tree // { errors = collision_errors ++ tree.errors; }
