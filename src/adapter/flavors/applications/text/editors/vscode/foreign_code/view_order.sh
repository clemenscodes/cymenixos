db="$HOME/.config/Code/User/globalStorage/state.vscdb"
key="workbench.activity.pinnedViewlets2"
if [ -f "$db" ]; then
  current=$(sqlite3 "$db" "select value from ItemTable where key = '$key';")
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
    sqlite3 "$db" "update ItemTable set value = '$updated' where key = '$key';"
  fi
  # Dragging the file view out of the explorer leaves the explorer empty and hidden,
  # move every view of that container back so the explorer is the first tab again.
  views=$(sqlite3 "$db" "select value from ItemTable where key = 'views.customizations';")
  if [ -n "$views" ]; then
    updated=$(printf '%s' "$views" | jq -c '
      .viewLocations["workbench.explorer.fileView"] as $c
      | if $c != null and $c != "workbench.view.explorer"
        then .viewLocations |= with_entries(select(.value != $c))
          | del(.viewContainerLocations[$c])
        else .
        end')
    sqlite3 "$db" "update ItemTable set value = '$updated' where key = 'views.customizations';"
  fi
fi
