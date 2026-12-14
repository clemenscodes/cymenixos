{ cymenixos, ... }:
let
  inherit (builtins) match;
  fido2 = cymenixos.tree.nodes."system/storage/unlocking/factors".adapters.fido2;
  salt = "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=";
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
        matcha.fingerprint = "3f8e1c2a5b7d4e9f";
        sequwitie.fingerprint = "8a1b2c3d4e5f6a7b";
      } salt).interface.key.card_fingerprints;
    expectation = {
      matcha = "3f8e1c2a5b7d4e9f";
      sequwitie = "8a1b2c3d4e5f6a7b";
    };
  }
  {
    name = "a fingerprint other than 16 hexadecimal digits in lowercase is an error at its field";
    outcome =
      map cymenixos.error.description
        (named_outcome { matcha.fingerprint = "3F8E1C2A"; } salt).errors;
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
      "the assertion asks every card for the hmac-secret of the line of its relying party and"
      + " its salt, with fido2-assert in the initramfs and in an image of its own";
    outcome = {
      inherit (assertion) challenge;
      secrets =
        match ".*card_secrets[(][)].*fido2-assert -G -r -h \"[$]card_device\".*" assertion.text
        != null;
      contents = map baseNameOf assertion.contents;
      programs = map baseNameOf assertion.programs;
      kernel = (outcome salt).interface.kernel;
    };
    expectation = {
      challenge = "cymenixos ${salt}\n";
      secrets = true;
      contents = [ "fido2-assert" ];
      programs = [ "fido2-assert" ];
      kernel.options = [ "HIDRAW" ];
    };
  }
]
