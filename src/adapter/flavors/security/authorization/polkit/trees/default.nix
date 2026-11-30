{ lib }:
let
  inherit (builtins) attrNames concatStringsSep groupBy;
  inherit (lib) concatMapStrings escapeShellArg;
  access_path = access: access.path;
  access_entry = access: "user:${access.account}:${access.permissions}";
  state_file = "/var/lib/cymenixos/file_trees";
  preamble = ''
    state_file=${state_file}
    next_file="$state_file.next"
    place_tree() {
      tree="$1"
      entries="$2"
      printf '%s\n' "$tree" >> "$next_file"
      if [ -e "$tree" ]; then
        setfacl --recursive --modify "$entries" -- "$tree"
        find "$tree" -type d -exec setfacl --default --modify "$entries" -- {} +
      else
        echo "the tree $tree is absent, so its grants wait for it" >&2
      fi
    }
    mkdir --parents /var/lib/cymenixos
    if [ -f "$state_file" ]; then
      while IFS= read -r tree; do
        if [ -e "$tree" ]; then
          setfacl --recursive --remove-all -- "$tree"
        fi
      done < "$state_file"
    fi
    printf "" > "$next_file"
  '';
  conclusion = ''
    mv --force "$next_file" "$state_file"
  '';
in
{
  inherit state_file;
  text =
    accesses:
    let
      tree_accesses = groupBy access_path accesses;
      tree_line =
        path:
        let
          entries = concatStringsSep "," (map access_entry tree_accesses.${path});
        in
        "place_tree ${escapeShellArg path} ${escapeShellArg entries}\n";
    in
    preamble + concatMapStrings tree_line (attrNames tree_accesses) + conclusion;
}
