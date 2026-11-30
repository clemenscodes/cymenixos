if [[ $TERM != "dumb" ]]; then
  eval "$(@starship@/bin/starship init zsh)"
fi
