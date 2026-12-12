{
  module_system,
  authority,
  error,
}:
tree:
let
  inherit (builtins)
    attrValues
    concatMap
    concatStringsSep
    elem
    elemAt
    filter
    genList
    hasAttr
    head
    length
    ;
  inherit (module_system.tree) identifier port_presence binding_presence;
  inherit (module_system) marker;
  port_nodes = filter port_presence (attrValues tree.nodes);
  machine_side = {
    marker = authority.machine_marker;
    text = "the machine";
  };
  account_side = {
    marker = authority.account_marker;
    text = "an account";
  };
  marker_presence = node: side: elem side.marker.name (marker.names node.port);
  binding_path = node: node.port.binding.port.path;
  binding_paths = map binding_path (filter binding_presence port_nodes);
  ancestor_depth = position: position + 1;
  ancestor_path = node: depth: genList (elemAt node.path) depth;
  port_path_presence =
    path:
    let
      path_identifier = identifier path;
    in
    hasAttr path_identifier tree.nodes
    && port_presence tree.nodes.${path_identifier};
  ancestor_ports =
    node:
    let
      depths = genList ancestor_depth (length node.path - 1);
      ancestor_paths = map (ancestor_path node) depths;
      port_paths = filter port_path_presence ancestor_paths;
      path_node = path: tree.nodes.${identifier path};
    in
    map path_node port_paths;
  ancestor_sides =
    ancestor:
    if marker_presence ancestor account_side then
      [ account_side ]
    else if elem ancestor.path binding_paths then
      [
        machine_side
        account_side
      ]
    else
      [ machine_side ];
  admitted_sides =
    node:
    let
      ancestors = ancestor_ports node;
      nearest_ancestor = elemAt ancestors (length ancestors - 1);
    in
    if elem (head node.path) authority.account_roots then
      [ account_side ]
    else if ancestors == [ ] then
      [ machine_side ]
    else
      ancestor_sides nearest_ancestor;
  side_text = side: side.text;
  side_texts =
    separator: sides:
    let
      texts = map side_text sides;
    in
    concatStringsSep separator texts;
  mismatch =
    node: stated_sides:
    error.mismatch.authority {
      directory = node.path;
      inherit (node) key;
      expectation = side_texts " or " (admitted_sides node);
      finding = side_texts " and " stated_sides;
    };
  absence =
    node:
    error.absence.authority {
      directory = node.path;
      inherit (node) key;
    };
  node_errors =
    node:
    let
      stated_sides = filter (marker_presence node) [
        machine_side
        account_side
      ];
      admitted_marking = filter (marker_presence node) (admitted_sides node);
      double_marking = length stated_sides > 1;
    in
    if double_marking then
      [ (mismatch node stated_sides) ]
    else if admitted_marking != [ ] then
      [ ]
    else if stated_sides != [ ] then
      [ (mismatch node stated_sides) ]
    else
      [ (absence node) ];
in
{
  errors = concatMap node_errors port_nodes;
}
