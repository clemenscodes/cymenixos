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
    digests = [
      "3267f600b8db88e22098cc57882c4b864c1afe90e1128191b64f6ce51cb4fcf3"
    ];
    exchange_keys = [ "/certificates/matcha_kek.pem" ];
    platform_key = "/certificates/matcha_pk.pem";
    signer = null;
  };
in
[
  {
    name = "the image, the certificates and the keys of Secure Boot are the interface";
    outcome = (uefi_image.implementation { inherit settings; }).interface;
    expectation = settings;
  }
]
