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
    name = "without a terminal the card here asks in the graphical session of the person";
    outcome = {
      prompt = hasInfix "/bin/pinentry-gnome3" signed.program.text;
      session = hasInfix "WAYLAND_DISPLAY=\"$display_name\"" signed.program.text;
      person = hasInfix "setpriv --reuid=\"$person_identifier\"" signed.program.text;
    };
    expectation = {
      prompt = true;
      session = true;
      person = true;
    };
  }
  {
    name = "a forwarded agent asks for the PIN once for every boot file";
    outcome = hasInfix "GET_PASSPHRASE --data X X PIN" signed.program.text;
    expectation = true;
  }
  {
    name = "the card here and a forwarded agent sign side by side, the first that signs wins";
    outcome =
      match ".*sign_here &.*sign_there &.*wait -n -p finished.*" signed.program.text
      != null;
    expectation = true;
  }
]
