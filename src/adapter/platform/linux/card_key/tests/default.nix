{ cymenixos, ... }:
let
  inherit (builtins) match;
  inherit (cymenixos.linux) card_key;
  plain = card_key.text {
    challenge_file = "/run/challenge";
    subject = "vault";
  };
  firmware = card_key.text {
    challenge_file = "/run/challenge";
    firmware_image = "/dev/mtd0";
    subject = "vault";
  };
in
[
  {
    name = "a challenge has one line of relying party and salt per card";
    outcome = card_key.challenge_text [
      {
        relying_party = "nani";
        salt = "c2FsdA==";
      }
    ];
    expectation = "nani c2FsdA==\n";
  }
  {
    name = "a key without the firmware digests the passphrase and the secret alone";
    outcome = {
      plain =
        match ".*printf '%s\\\\n%s' \"[$]1\" \"[$]secret\" [|] sha256sum.*" plain
        != null;
      reading = match ".*/dev/mtd0.*" plain != null;
    };
    expectation = {
      plain = true;
      reading = false;
    };
  }
  {
    name = "a key with the firmware reads the image once and appends its digest";
    outcome = {
      digest =
        match ".*printf '%s\\\\n%s\\\\n%s' \"[$]1\" \"[$]secret\" \"[$]firmware_digest\".*" firmware
        != null;
      reading = match ".*sha256sum < /dev/mtd0.*" firmware != null;
    };
    expectation = {
      digest = true;
      reading = true;
    };
  }
]
