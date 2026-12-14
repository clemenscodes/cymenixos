{ cymenixos }:
let
  inherit (cymenixos) process;
  inherit (cymenixos.packages) coreutils;
  inherit (cymenixos.packages.lib) optional;
in
node:
let
  inherit (node) mount_point;
  owner = node.owner or null;
  ownership_invocation = process.invocation "${coreutils}/bin/chown" [
    owner
    mount_point
  ];
in
optional (owner != null && mount_point != null) {
  phases.transition = [ ownership_invocation ];
}
