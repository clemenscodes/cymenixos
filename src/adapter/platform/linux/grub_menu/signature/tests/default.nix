{ cymenixos, ... }:
let
  inherit (builtins) head length;
  signature = import ../. {
    inherit (cymenixos) packages process;
  };
  outcome =
    settings:
    signature {
      inherit settings;
      boot_directory = "/boot/cymenixos";
      menu_directory = "/boot/grub";
    };
  signed = outcome {
    public_keys = [ "/keys/card.gpg" ];
    signer = "0123ABCD";
  };
  step = head signed.steps;
in
[
  {
    name = "a bootloader without a signature signs nothing";
    outcome = length (outcome null).steps;
    expectation = 0;
  }
  {
    name = "a signature signs the boot files once the menu is written";
    outcome = {
      inherit (step) name predecessors;
    };
    expectation = {
      name = "boot_signature";
      predecessors = [ "activation" ];
    };
  }
]
