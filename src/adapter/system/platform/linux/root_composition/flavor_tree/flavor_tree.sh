unfold_directory() {
  local directory="$1"
  local origin
  origin=$(readlink "$directory")
  rm "$directory"
  mkdir "$directory"
  for name in "$origin"/*; do
    ln --symbolic "$name" "$directory/${name##*/}"
  done
}
prepare_parent() {
  local relative="${1#"$out"}"
  local current="$out"
  local component
  IFS=/ read -r -a components <<< "${relative#/}"
  for component in "${components[@]:0:${#components[@]}-1}"; do
    current="$current/$component"
    if [ -L "$current" ] && [ -d "$current" ]; then
      unfold_directory "$current"
    elif [ ! -e "$current" ]; then
      mkdir "$current"
    fi
  done
}
mkdir "$out"
jq --raw-output '.[] | [.kind, .path, (.source // .target // "")] | @tsv' "$configuration" |
  while IFS=$'\t' read -r kind path origin; do
    tree_path="$out$path"
    prepare_parent "$tree_path"
    case "$kind" in
    directory)
      if [ -L "$tree_path" ]; then
        unfold_directory "$tree_path"
      fi
      mkdir --parents "$tree_path"
      ;;
    mirror)
      if [ -L "$tree_path" ]; then
        unfold_directory "$tree_path"
      fi
      mkdir --parents "$tree_path"
      for name in "$origin"/*; do
        if [ ! -e "$tree_path/${name##*/}" ] && [ ! -L "$tree_path/${name##*/}" ]; then
          ln --symbolic "$name" "$tree_path/${name##*/}"
        fi
      done
      ;;
    link | file)
      if [ -L "$tree_path" ] || [ -e "$tree_path" ]; then
        rm --recursive --force "$tree_path"
      fi
      ln --symbolic "$origin" "$tree_path"
      ;;
    *)
      echo "flavor-tree: entry $path of unknown kind $kind" >&2
      exit 1
      ;;
    esac
  done
