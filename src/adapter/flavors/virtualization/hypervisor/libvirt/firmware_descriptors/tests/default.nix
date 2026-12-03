_:
let
  inherit (builtins) match;
  descriptors = import ../. {
    emulator = "/qemu";
    stdenvNoCC.mkDerivation = attributes: attributes;
  };
  presence = pattern: match pattern descriptors.buildPhase != null;
in
[
  {
    name = "the descriptors are read from the firmware of the emulator";
    outcome = presence ".*for descriptor in \"/qemu/share/qemu/firmware/\"[*][.]json.*";
    expectation = true;
  }
  {
    name = "every descriptor names the firmware below the path of the FHS";
    outcome = presence ".*s[|]/qemu/share/qemu/[|]/usr/share/qemu/[|]g.*";
    expectation = true;
  }
]
