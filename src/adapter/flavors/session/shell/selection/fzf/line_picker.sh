query="${1-}"
lines="$(rg --line-number --no-heading --color=never "")"
selection="$(fzf --query="$query" --delimiter=: --nth=3.. <<<"$lines")"
cut --delimiter=: --fields=1,2 <<<"$selection"
