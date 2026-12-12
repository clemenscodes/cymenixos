{ cymenixos, ... }:
let
  inherit (builtins) match;
  pinentry_text = import ../. {
    packages = cymenixos.packages // {
      writeShellApplication = program: program.text;
    };
  };
  presence = pattern: match ".*${pattern}.*" pinentry_text != null;
  survivor_pattern =
    "if [[] -d \"/proc/[$]stopped_pid\" []]; then\n"
    + " *echo \"card-pinentry: process";
in
[
  {
    name =
      "a request of a race that already ended stops in silence, and only a request that still"
      + " runs and refuses its stop is named";
    outcome = {
      capture = presence "if ! stop_text=[$][(]kill \"[$]stopped_pid\" 2>&1[)]; then";
      survivor = presence survivor_pattern;
      noise = presence "ended before its stop";
    };
    expectation = {
      capture = true;
      survivor = true;
      noise = false;
    };
  }
]
