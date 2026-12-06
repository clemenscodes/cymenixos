_:
let
  writer = import ../. {
    coreutils = "/coreutils";
    fakeroot = "/fakeroot";
    gnused = "/gnused";
    nix = "/nix";
    cymenixos = "/cymenixos";
    util-linux = "/util-linux";
    writeShellApplication = application: application;
    text = "truncate --size 1G disk.raw\n";
  };
in
[
  {
    name = "the writer of the image runs its text with the tools of no format and the command line";
    outcome = writer;
    expectation = {
      name = "disk-image";
      runtimeInputs = [
        "/coreutils"
        "/fakeroot"
        "/gnused"
        "/cymenixos"
        "/nix"
        "/util-linux"
      ];
      text = "truncate --size 1G disk.raw\n";
    };
  }
]
