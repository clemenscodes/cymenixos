{ cymenixos, ... }:
let
  inherit (builtins) match;
  text = cymenixos.linux.creation_guard { inherit cymenixos; } {
    program_name = "ext4-creation";
    format = "ext4";
  };
  presence = pattern: match pattern text != null;
in
[
  {
    name = "the guard ends with success where the device already has the format";
    outcome = presence ".*if signature-probe \"[$]device\" ext4; then\n  exit 0\n.*";
    expectation = true;
  }
  {
    name = "the guard refuses a device that contains anything but nothing";
    outcome = presence ".*-ne 4 .*error: ext4-creation: [$]device is not empty, refused.*exit 1.*";
    expectation = true;
  }
]
