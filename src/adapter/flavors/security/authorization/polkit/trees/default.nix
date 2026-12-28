{ lib }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    groupBy
    head
    ;
  inherit (lib) concatMapStrings escapeShellArg;
  access_path = access: access.path;
  access_entry = access: "user:${access.account}:${access.permissions}";
  state_file = "/var/lib/cymenixos/file_trees";
  preamble = ''
    state_file=${state_file}
    next_file="$state_file.next"
    assume_owner() {
      owner="$1"
      shift
      setpriv --reuid "$owner" --regid "$owner" --init-groups -- "$@"
    }
    location_tree() {
      owner="$1"
      tree="$2"
      entries="$3"
      printf '%s %s\n' "$owner" "$tree" >> "$next_file"
      if assume_owner "$owner" test -e "$tree"; then
        assume_owner "$owner" find -P "$tree" ! -user "$owner" -prune -o \
          -exec setfacl --physical --modify "$entries" -- {} +
        assume_owner "$owner" find -P "$tree" ! -user "$owner" -prune -o \
          -type d -exec setfacl --physical --default --modify "$entries" -- {} +
      else
        echo "file-tree-access: $tree absent, grants pending" >&2
      fi
    }
    mkdir --parents /var/lib/cymenixos
    if [ -f "$state_file" ]; then
      while IFS=' ' read -r owner tree; do
        if assume_owner "$owner" test -e "$tree"; then
          assume_owner "$owner" find -P "$tree" ! -user "$owner" -prune -o \
            -exec setfacl --physical --remove-all -- {} +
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
          path_accesses = tree_accesses.${path};
          inherit (head path_accesses) owner;
          entries = concatStringsSep "," (map access_entry path_accesses);
          arguments = map escapeShellArg [
            owner
            path
            entries
          ];
        in
        "location_tree ${concatStringsSep " " arguments}\n";
    in
    preamble + concatMapStrings tree_line (attrNames tree_accesses) + conclusion;
}
