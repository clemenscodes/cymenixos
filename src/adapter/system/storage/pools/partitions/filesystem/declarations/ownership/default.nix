{ cymenixos }:
let
  inherit (cymenixos) process;
  inherit (cymenixos.packages) coreutils util-linux writeShellApplication;
  inherit (cymenixos.packages.lib) optional;
in
node:
let
  inherit (node) mount_point;
  owner = node.owner or null;
  ownership_program = writeShellApplication {
    name = "mount-ownership";
    runtimeInputs = [
      coreutils
      util-linux
    ];
    runtimeEnv.SOURCE_PREFIX = cymenixos.linux.absent_pools.source_prefix;
    text = ''
      source=$(findmnt --noheadings --first-only --output SOURCE --target "$2")
      if [ "''${source#"$SOURCE_PREFIX"}" = "$source" ]; then
        chown "$1" "$2"
      fi
    '';
  };
  ownership_invocation =
    process.invocation "${ownership_program}/bin/mount-ownership"
      [
        owner
        mount_point
      ];
in
optional (owner != null && mount_point != null) {
  phases.transition = [ ownership_invocation ];
}
