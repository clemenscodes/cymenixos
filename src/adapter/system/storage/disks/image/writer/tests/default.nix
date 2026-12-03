_:
let
  writer = import ../. {
    coreutils = "/coreutils";
    fakeroot = "/fakeroot";
    gnused = "/gnused";
    nix = "/nix";
    util-linux = "/util-linux";
    writeShellApplication = application: application;
    text = "truncate --size 1G disk.raw\n";
  };
in
[
  {
    name = "the writer of the image runs its text with the tools of no format";
    outcome = writer;
    expectation = {
      name = "disk-image";
      runtimeInputs = [
        "/coreutils"
        "/fakeroot"
        "/gnused"
        "/nix"
        "/util-linux"
      ];
      text = "truncate --size 1G disk.raw\n";
    };
  }
]
