db="$HOME/.config/Code/User/globalStorage/state.vscdb"
key="workbench.activity.pinnedViewlets2"
query() {
  sqlite3 -cmd ".timeout 5000" "$db" "$1"
}
quoted() {
  printf "'%s'" "${1//\'/\'\'}"
}
if [ ! -f "$db" ]; then
  exit 0
fi
if ! current=$(query "select value from ItemTable where key = '$key';"); then
  echo "error: vscode-view-order: $db unreadable, order unchanged" >&2
  exit 0
fi
if [ -n "$current" ]; then
  updated=$(printf '%s' "$current" | jq -c '
    ["workbench.view.explorer",
     "workbench.view.search",
     "workbench.view.extension.test",
     "workbench.view.debug",
     "workbench.view.scm",
     "workbench.view.extension.containersView",
     "workbench.view.extension.dockerView"] as $first
    | sort_by(.id as $id
        | ($first | index($id)) as $i
        | if $i != null then $i
          elif $id == "workbench.view.extension.moonConsole" then 998
          elif $id == "workbench.view.extensions" then 999
          else 100
          end)')
  if ! query "update ItemTable set value = $(quoted "$updated") where key = '$key';"; then
    echo "error: vscode-view-order: $db locked, order unchanged" >&2
    exit 0
  fi
fi
# Dragging the file view out of the explorer leaves the explorer empty and hidden,
# move every view of that container back so the explorer is the first tab again.
if ! views=$(query "select value from ItemTable where key = 'views.customizations';"); then
  echo "error: vscode-view-order: $db unreadable, views unchanged" >&2
  exit 0
fi
if [ -n "$views" ]; then
  updated=$(printf '%s' "$views" | jq -c '
    .viewLocations["workbench.explorer.fileView"] as $c
    | if $c != null and $c != "workbench.view.explorer"
      then .viewLocations |= with_entries(select(.value != $c))
        | del(.viewContainerLocations[$c])
      else .
      end')
  if ! query "update ItemTable set value = $(quoted "$updated") where key = 'views.customizations';"; then
    echo "error: vscode-view-order: $db locked, views unchanged" >&2
    exit 0
  fi
fi
