{ cymenixos }:
let
  inherit (cymenixos.tree.families."flavors/security/secrets/publication_probe")
    probe
    ;
  stated = probe {
    owner = "age";
    published_paths = [ "/run/secrets/home/alice/gh/token" ];
    private_directories = [ "home/alice" ];
  };
in
[
  {
    name = "a publication probe is named for the adapter whose generations it reads";
    outcome = {
      inherit (stated) name expectation;
      program = baseNameOf stated.invocation.program;
    };
    expectation = {
      name = "secret_publication_age";
      expectation = "secrets of age written as links into their generation";
      program = "secret-publication-age-probe";
    };
  }
]
