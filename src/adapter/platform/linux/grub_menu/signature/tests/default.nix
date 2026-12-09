{ cymenixos, ... }:
let
  inherit (builtins) head length match;
  inherit (cymenixos.packages.lib) hasInfix;
  forwarded_socket = "$runtime_directory/gnupg/S.gpg-agent.remote";
  machine_sockets = "\"$runtime_directory\"/gnupg-remote/*/S.gpg-agent";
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
  remote_signing = "sign_pending \"$remote_name\" \"$home/remote.$remote_name\" \"\"";
  race_pattern = ".*sign_here &.*sign_there \"[$]remote_name\" &.*wait -n -p finished.*";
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
    name = "a signature signs through every agent the person forwarded";
    outcome = {
      socket = hasInfix forwarded_socket signed.program.text;
      machines = hasInfix machine_sockets signed.program.text;
      autostart = hasInfix "--no-autostart" signed.program.text;
    };
    expectation = {
      socket = true;
      machines = true;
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
    name = "a forwarded agent asks for the PIN with the pinentry of its own machine";
    outcome = hasInfix remote_signing signed.program.text;
    expectation = true;
  }
  {
    name = "the card here and every forwarded agent sign side by side, the first wins";
    outcome = match race_pattern signed.program.text != null;
    expectation = true;
  }
]
