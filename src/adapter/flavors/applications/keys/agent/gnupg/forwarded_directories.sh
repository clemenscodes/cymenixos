for agent_name in "$@"; do
  agent_home="/run/user/$(id -u)/gnupg-remote/$agent_name"
  install --directory --mode 0700 "$agent_home"
  GNUPGHOME="$agent_home" gpgconf --create-socketdir
done
exec sleep infinity
