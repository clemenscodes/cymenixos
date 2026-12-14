{ cymenixos }:
let
  inherit (cymenixos.tree.families."flavors/security/secrets/placement_probe")
    probe
    ;
  stated = probe {
    owner = "age";
    placed_paths = [ "/run/secrets/home/alice/gh/token" ];
    private_directories = [ "home/alice" ];
  };
in
[
  {
    name = "a placement probe is named for the adapter whose generations it reads";
    outcome = {
      inherit (stated) name expectation;
      program = baseNameOf stated.invocation.program;
    };
    expectation = {
      name = "secret_placement_age";
      expectation = "secrets of age placed as links into their generation";
      program = "secret-placement-age-probe";
    };
  }
]
