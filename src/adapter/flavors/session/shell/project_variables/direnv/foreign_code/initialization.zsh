eval "$(direnv hook zsh)"

# When direnv loads a devshell (adds nix store paths to XDG_DATA_DIRS),
# pick up any zsh completions those packages installed via installShellFiles.
autoload -Uz add-zsh-hook
_direnv_pickup_completions() {
  [[ -z "$XDG_DATA_DIRS" ]] && return
  local sig="$XDG_DATA_DIRS"
  [[ "$sig" == "$_LAST_XDG_DATA_DIRS_SIG" ]] && return
  export _LAST_XDG_DATA_DIRS_SIG="$sig"
  local added=0 d
  for d in ${(s/:/)XDG_DATA_DIRS}; do
    if [[ -d "$d/zsh/site-functions" ]]; then
      if [[ -z ${fpath[(r)$d/zsh/site-functions]} ]]; then
        fpath=("$d/zsh/site-functions" $fpath)
        added=1
      fi
    fi
  done
  if (( added )); then
    autoload -Uz compinit
    compinit -i -d "${ZSH_COMPDUMP:-${ZDOTDIR:-$HOME}/.zcompdump}"
  fi
}
add-zsh-hook precmd _direnv_pickup_completions

eval "$(@direnv@/bin/direnv hook zsh)"
