_:
let
  writer = import ../. {
    coreutils = "/coreutils";
    fakeroot = "/fakeroot";
    gnused = "/gnused";
    util-linux = "/util-linux";
    xorriso = "/xorriso";
    writeShellApplication = application: application;
    text = "xorriso -as mkisofs\n";
  };
in
[
  {
    name = "the writer of the optical image runs its text with xorriso";
    outcome = writer;
    expectation = {
      name = "optical-image";
      runtimeInputs = [
        "/coreutils"
        "/fakeroot"
        "/gnused"
        "/util-linux"
        "/xorriso"
      ];
      text = "xorriso -as mkisofs\n";
    };
  }
]
