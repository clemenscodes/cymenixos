{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) busybox;
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
  activation_order.predecessors = [ "activation" ];
in
adapter {
  port = ports.flavors.banner;
  name = "console";
  receivers = [ ports.flavors.base.hierarchy ];
  implementation =
    { node, ... }:
    let
      report = process.invocation "${busybox}/bin/busybox" [
        "echo"
        node.text
      ];
      report_step = process.step "banner" report activation_order;
    in
    {
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          steps.transition = [ report_step ];
        })
      ];
    };
}
