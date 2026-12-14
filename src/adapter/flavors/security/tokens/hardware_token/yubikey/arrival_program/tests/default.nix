{ cymenixos, ... }:
let
  inherit (cymenixos.packages) callPackage;
  inherit (cymenixos.packages.lib) hasInfix;
  arrival_program = callPackage ../. {
    shared_programs = [ "/nix/store/shared/bin/shared" ];
    account_programs = [
      {
        account = "alice";
        programs = [ "/nix/store/learning/bin/learning" ];
      }
    ];
  };
  script = arrival_program.text;
  presence = text: hasInfix text script;
in
[
  {
    name = "the arrival program is the program token-arrival";
    outcome = arrival_program.meta.mainProgram;
    expectation = "token-arrival";
  }
  {
    name = "the programs of the machine run for every account";
    outcome = presence "arrival_programs=(/nix/store/shared/bin/shared)\n";
    expectation = true;
  }
  {
    name = "the programs of an account run for that account alone";
    outcome = presence "alice) arrival_programs+=(/nix/store/learning/bin/learning) ;;";
    expectation = true;
  }
  {
    name = "a token arrives as an interface of USB of the class of smart cards";
    outcome = presence "/bInterfaceClass\")\" = 0b ]";
    expectation = true;
  }
  {
    name = "an account without an arrival program waits without watching";
    outcome = presence "exec sleep infinity";
    expectation = true;
  }
]
