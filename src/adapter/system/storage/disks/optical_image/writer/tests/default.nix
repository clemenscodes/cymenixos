_:
let
  writer = import ../. {
    coreutils = "/coreutils";
    fakeroot = "/fakeroot";
    gnused = "/gnused";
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
        "/xorriso"
      ];
      text = "xorriso -as mkisofs\n";
    };
  }
]
