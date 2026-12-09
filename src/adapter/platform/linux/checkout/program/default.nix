{ coreutils, writeShellApplication }:
writeShellApplication {
  name = "checkout";
  runtimeInputs = [ coreutils ];
  text = ''
    target_path="$1"
    source_path="$2"
    placed_path="/var/lib/cymenixos/trees$target_path"
    if [ ! -e "$target_path" ] && [ -d "$placed_path" ]; then
      source_path="$placed_path"
    fi
    if [ ! -e "$target_path" ]; then
      if [ ! -d "$source_path" ]; then
        echo "error: checkout: no source $source_path" >&2
        exit 1
      fi
      temporary_tree="$target_path.checkout"
      mkdir --parents "$(dirname "$target_path")"
      rm --recursive --force "$temporary_tree"
      cp --recursive "$source_path" "$temporary_tree"
      chmod --recursive u+w "$temporary_tree"
      mv --no-target-directory "$temporary_tree" "$target_path"
      echo "checkout: seeded $target_path from $source_path"
    fi
  '';
}
