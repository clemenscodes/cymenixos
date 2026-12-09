for agent_name in "$@"; do
  agent_home="/run/user/$(id -u)/gnupg-remote/$agent_name"
  install --directory --mode 0700 "$agent_home"
  GNUPGHOME="$agent_home" gpgconf --create-socketdir
  agent_socket=$(GNUPGHOME="$agent_home" gpgconf --list-dirs agent-socket)
  ln --symbolic --force --no-dereference "$agent_home/S.gpg-agent" "$agent_socket"
done
exec sleep infinity
