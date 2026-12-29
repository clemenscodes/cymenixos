{ packages, process }:
let
  inherit (packages)
    coreutils
    dropbear
    gnugrep
    iproute2
    writeShellApplication
    ;
  status_program = writeShellApplication {
    name = "memory-status";
    runtimeInputs = [
      coreutils
      dropbear
      gnugrep
      iproute2
    ];
    text = ''
      host_key="$1"
      shift
      while true; do
        addresses=$(ip -4 -brief address show scope global | tr -s ' ' | cut -d ' ' -f 1,3)
        fingerprint=$(dropbearkey -y -f "$host_key" | grep '^Fingerprint' || echo "no host key yet")
        for terminal in "$@"; do
          {
            printf '\033[H\033[2J'
            printf 'cymenixos-memory: the system in memory of CymenixOS\n\n'
            printf 'It has no login on this console.\n'
            printf 'It waits for cymenixos deploy over SSH as root.\n\n'
            printf 'It runs from memory. If it started from a stick, remove the stick now,\n'
            printf 'or the machine starts from the stick again after the installation.\n\n'
            printf 'Addresses:\n%s\n\n' "''${addresses:-none yet}"
            printf 'Host key: %s\n' "$fingerprint"
          } > "/dev/$terminal"
        done
        sleep 5
      done
    '';
  };
in
{
  invocation =
    host_key: terminals:
    process.invocation "${status_program}/bin/memory-status" (
      [ host_key ] ++ terminals
    );
}
