{ cymenixos, ... }:
let
  inherit (builtins)
    filter
    isList
    length
    match
    split
    ;
  fido2 = cymenixos.tree.nodes."system/storage/unlocking/factors".adapters.fido2;
  salt = "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=";
  sealing_salt = "KG6BYUy8TcrtQz5WM4l670zvx/poQWDnemOEJ5JmgZ8=";
  recipient = "age1sfewdzwvqav4hxtrlcfnpfly9gyn5s00qrtgrea260jnxwq7d3wq8wpndm";
  named_outcome =
    cards: stated_salt:
    fido2.implementation {
      settings = {
        relying_party = "cymenixos";
        salt = stated_salt;
        inherit cards;
      };
    };
  outcome = named_outcome { };
  matches = pattern: text: length (filter isList (split pattern text));
  inherit ((outcome salt).interface) assertion;
in
[
  {
    name = "a card states its relying party, its salt and the modules of its bus as its key";
    outcome = (outcome salt).interface.key;
    expectation = {
      origin = "card";
      path = null;
      relying_party = "cymenixos";
      inherit salt;
      card_fingerprints = { };
      sealing = {
        salt = sealing_salt;
        recipients = { };
      };
      modules = [
        "usbhid"
        "hid_generic"
        "xhci_pci"
        "ehci_pci"
      ];
    };
  }
  {
    name = "a card names the cards that answer it by their fingerprints";
    outcome =
      (named_outcome {
        matcha = {
          fingerprint = "3f8e1c2a5b7d4e9f";
          recipient = null;
        };
        sequwitie = {
          fingerprint = "8a1b2c3d4e5f6a7b";
          recipient = null;
        };
      } salt).interface.key.card_fingerprints;
    expectation = {
      matcha = "3f8e1c2a5b7d4e9f";
      sequwitie = "8a1b2c3d4e5f6a7b";
    };
  }
  {
    name = "a card names the recipient its key of the sealing yields by the name of the card";
    outcome =
      (named_outcome {
        matcha = {
          fingerprint = "3f8e1c2a5b7d4e9f";
          inherit recipient;
        };
        sequwitie = {
          fingerprint = "8a1b2c3d4e5f6a7b";
          recipient = null;
        };
      } salt).interface.key.sealing.recipients;
    expectation = {
      matcha = recipient;
    };
  }
  {
    name = "a recipient other than one of age of X25519 is an error at its field";
    outcome =
      map cymenixos.error.description
        (named_outcome {
          matcha = {
            fingerprint = "3f8e1c2a5b7d4e9f";
            recipient = "age1yubikey1qwerty";
          };
        } salt).errors;
    expectation = [
      "cards.matcha.recipient: expected a recipient of age of X25519, found age1yubikey1qwerty"
    ];
  }
  {
    name = "a fingerprint other than 16 hexadecimal digits in lowercase is an error at its field";
    outcome =
      map cymenixos.error.description
        (named_outcome {
          matcha = {
            fingerprint = "3F8E1C2A";
            recipient = null;
          };
        } salt).errors;
    expectation = [
      "cards.matcha.fingerprint: expected 16 hexadecimal digits in lowercase, found 3F8E1C2A"
    ];
  }
  {
    name = "a salt of other than 32 bytes in base64 is an error at its field";
    outcome = map cymenixos.error.description (outcome "c2FsdA==").errors;
    expectation = [
      "salt: expected 32 bytes in base64, found c2FsdA=="
    ];
  }
  {
    name = "a card hands the command of the machine the programs of libfido2";
    outcome = {
      inherit (fido2) realizations kernel_interfaces;
      programs = map (
        stated: map (program: program.pname) stated.command.programs
      ) (outcome salt).interface.realization.root;
    };
    expectation = {
      realizations = [ "root" ];
      kernel_interfaces = [ "linux" ];
      programs = [ [ "libfido2" ] ];
    };
  }
  {
    name =
      "the assertion asks every card for the hmac-secret of the salt of the unlocking and of the"
      + " salt of the sealing in one touch, with fido2-assert in the initramfs and in an image of"
      + " its own";
    outcome = {
      inherit (assertion) challenge;
      secrets =
        match ".*card_secrets[(][)].*fido2-assert -G -r -h \"[$]card_device\".*" assertion.text
        != null;
      salts =
        match ".*read -r relying_party salt sealing_salt.*[$]sealing_salt.*" assertion.text
        != null;
      halves = match ".*head -c 32.*tail -c 32.*" assertion.text != null;
      contents = map baseNameOf assertion.contents;
      programs = map baseNameOf assertion.programs;
      kernel = (outcome salt).interface.kernel;
    };
    expectation = {
      challenge = "cymenixos ${salt} ${sealing_salt}\n";
      secrets = true;
      salts = true;
      halves = true;
      contents = [ "fido2-assert" ];
      programs = [ "fido2-assert" ];
      kernel.options = [ "HIDRAW" ];
    };
  }
  {
    name =
      "a start asks a card exactly once for the unlocking and the sealing alike, and never"
      + " through PIV or PKCS#11";
    outcome = {
      requests = matches "fido2-assert -G" assertion.text;
      challenge_lines = matches "\n" assertion.challenge;
      smart_card =
        match "(.*pkcs11.*|.*PIV.*|.*piv.*|.*age .*)" assertion.text != null;
    };
    expectation = {
      requests = 1;
      challenge_lines = 1;
      smart_card = false;
    };
  }
]
