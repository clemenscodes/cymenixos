herdr session list --json | jq -r '.sessions[] | [.name, .running] | @tsv' |
  while IFS=$'\t' read -r name running; do
    if [ "$running" != true ]; then
      echo "$name: (stopped)"
      continue
    fi
    echo "$name:"
    herdr --session "$name" api snapshot | jq -r '
      .result.snapshot as $snap
      | ($snap.workspaces | map({key: .workspace_id, value: .label}) | from_entries) as $ws
      | $snap.panes[]
      | "  \($ws[.workspace_id]) [\(.display_agent // .agent // "shell")] \(.foreground_cwd // .cwd)"
    '
  done
