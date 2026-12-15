{ emulation, platform, ... }:
let
  inherit (builtins)
    getContext
    hasAttr
    match
    ;
  installation = emulation.installation {
    name = "minimal";
    inherit platform;
    system = platform.packages.lib.recursiveUpdate emulation.system {
      storage.disks.adapter = "device";
    };
    flavor = emulation.console_flavor;
    stick_serial = "cymenixos-stick";
  };
  inherit (installation) target;
  texts = installation.minimal_texts target;
  context = getContext texts.install;
  generation_path = builtins.unsafeDiscardStringContext "${target.generation}";
  derivation_path = builtins.unsafeDiscardStringContext target.generation.drvPath;
in
[
  {
    name =
      "the minimal stick names the derivation of the target as a source, never the"
      + " generation it builds";
    outcome = {
      derivation = context.${derivation_path} or null;
      generation = hasAttr generation_path context;
    };
    expectation = {
      derivation.path = true;
      generation = false;
    };
  }
  {
    name = "the minimal stick installs from the network into the store of the disks";
    outcome = match ".*--closure-network .*\\.drv.*" texts.install != null;
    expectation = true;
  }
]
