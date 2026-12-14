query="${1-}"
lines="$(@line_listing@)"
selection="$(fzf --query="$query" --delimiter=: --nth=3.. <<<"$lines")"
cut --delimiter=: --fields=1,2 <<<"$selection"
