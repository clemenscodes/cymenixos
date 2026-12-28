{ cymenixos, ... }:
let
  inherit (builtins) match;
  inherit (cymenixos.packages) callPackage;
  graphics_bios = callPackage ../. {
    graphics_bios = {
      image = {
        url = "https://example.org/update.iso";
        hash = "sha256-joqG3+ujgcwotFI7ImQixp7dLCyIxNHvUrMFndvfkqY=";
      };
      member = {
        path = "FLASH/GNET94WW/$01E2000.FL1";
        offset = 16384;
      };
      digest = "48e9ddb9c119a720d58d5e64d1c38486d587679e4dc138269177e127f8fc266e";
      identifier = "8086,0406";
    };
  };
  text_presence =
    pattern: match "[^%]*${pattern}[^%]*" graphics_bios.buildPhase != null;
in
[
  {
    name =
      "the graphics BIOS copies the member at its offset from the boot image of the update "
      + "and retains the section with its digest alone";
    outcome = map text_presence [
      "mcopy -i boot[.]img@@16384 '::/FLASH/GNET94WW/[$]01E2000[.]FL1' firmware[.]bin"
      "= 48e9ddb9c119a720d58d5e64d1c38486d587679e4dc138269177e127f8fc266e"
      "exit 1"
    ];
    expectation = [
      true
      true
      true
    ];
  }
]
