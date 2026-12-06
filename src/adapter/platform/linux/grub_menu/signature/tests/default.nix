{ cymenixos, ... }:
let
  inherit (builtins) head length match;
  inherit (cymenixos.packages.lib) hasInfix;
  forwarded_socket = "/run/user/\${SUDO_UID-0}/gnupg/S.gpg-agent.remote";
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
  {
    name = "a signature signs through the agent the person who runs it forwarded";
    outcome = {
      socket = hasInfix forwarded_socket signed.program.text;
      autostart = hasInfix "--no-autostart" signed.program.text;
    };
    expectation = {
      socket = true;
      autostart = true;
    };
  }
  {
    name = "a signature asks the card here before it asks a forwarded agent";
    outcome =
      match ".*--card-status.*socket_candidate=.*" signed.program.text != null;
    expectation = true;
  }
]
