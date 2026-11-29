{
  core,
  packages,
  ...
}: let
  inherit (core.module_system) adapter structure type;
in
  adapter {
    port = core.startup.ports.kernel;
    name = "linux";
    settings = structure.closed "linux" {
      package = structure.field type.derivation {default = packages.linux;};
    };
    implementation = {
      settings,
      contributions,
      ...
    }: {
      interface = {
        image = "${settings.package}/bzImage";
        inherit (settings.package) modules version;
        parameters = builtins.concatMap (contribution: contribution.parameters or []) contributions;
      };
    };
  }
