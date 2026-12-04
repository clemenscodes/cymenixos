{ cymenixos, ... }:
let
  ports.system.startup.signature = {
    key = "system.startup.signature";
    dependencies = { };
  };
  uefi_image = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
    };
  };
  settings = {
    image = "/signed/BOOTX64.EFI";
    certificates = [ "/certificates/matcha.pem" ];
    signer = null;
  };
in
[
  {
    name = "the signed image and its certificates are the interface of the signature";
    outcome = (uefi_image.implementation { inherit settings; }).interface;
    expectation = settings;
  }
]
