{ cymenixos }:
let
  inherit (cymenixos) contribution process;
  inherit (cymenixos.packages) coreutils;
  inherit (cymenixos.packages.lib) optional;
in
node:
let
  inherit (node) mount_point;
  owner = node.owner or null;
  ownership_step =
    process.step "ownership ${mount_point}"
      (process.invocation "${coreutils}/bin/chown" [
        owner
        mount_point
      ])
      {
        predecessors = [ "activation" ];
      };
in
optional (owner != null && mount_point != null) (
  contribution cymenixos.ports.flavors.base.hierarchy {
    steps.transition = [ ownership_step ];
  }
)
