{ cymenixos, ... }:
let
  inherit (builtins) baseNameOf;
  ports.system.startup.signature = {
    key = "system.startup.signature";
    dependencies = { };
  };
  ports.flavors.security.tokens.hardware_token = {
    key = "flavors.(flavor).security.tokens.hardware_token";
    dependencies = { };
  };
  uefi_image = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
    };
  };
  card_signer = {
    key = "pkcs11:id=%02;type=private";
    certificate = "/certificates/matcha.pem";
    engine = null;
  };
  settings = {
    image = "/signed/BOOTX64.EFI";
    certificates = [ "/certificates/matcha.pem" ];
    digests = [
      "3267f600b8db88e22098cc57882c4b864c1afe90e1128191b64f6ce51cb4fcf3"
    ];
    exchange_keys = [ "/certificates/matcha_kek.pem" ];
    platform_key = "/certificates/matcha_pk.pem";
    platform_update = "/certificates/matcha_pk.auth";
    signing = {
      hardware_tokens = false;
      signer = null;
    };
  };
  token_signature = {
    image_program = "/nix/store/a-token/bin/token_image_signature";
    file_program = "/nix/store/a-token/bin/token_file_signature";
  };
  token_dependencies.tokens.hardware_token = {
    "desktop.yubikey".signature = token_signature;
    "gaming.yubikey".signature = token_signature;
  };
  absent_dependencies.tokens.hardware_token = { };
  yielded_outcome =
    dependencies: signing:
    uefi_image.implementation {
      settings = settings // {
        inherit signing;
      };
      inherit dependencies;
    };
  outcome =
    dependencies: signing: (yielded_outcome dependencies signing).interface;
  interface = outcome absent_dependencies settings.signing;
  key_signed = outcome absent_dependencies {
    hardware_tokens = false;
    signer = card_signer // {
      key = "/keys/db.key";
    };
  };
  token_signed = outcome token_dependencies {
    hardware_tokens = true;
    signer = card_signer;
  };
  program_names = stated: {
    image =
      if stated.signing.image == null then null else baseNameOf stated.signing.image;
    file =
      if stated.signing.file == null then null else baseNameOf stated.signing.file;
  };
  error_finding = stated_error: stated_error.finding;
  absence_errors =
    (yielded_outcome absent_dependencies {
      hardware_tokens = true;
      signer = card_signer;
    }).errors;
in
[
  {
    name = "the image, the certificates and the keys of Secure Boot are the interface";
    outcome = removeAttrs interface [
      "signing"
      "verification"
      "realization"
    ];
    expectation = removeAttrs settings [ "signing" ];
  }
  {
    name =
      "the programs of EFI are signed only with a signer, and the boot files only through"
      + " the hardware tokens";
    outcome = map program_names [
      interface
      key_signed
      token_signed
    ];
    expectation = [
      {
        image = null;
        file = null;
      }
      {
        image = "efi-signature";
        file = null;
      }
      {
        image = "efi-signature";
        file = "boot-signature";
      }
    ];
  }
  {
    name = "a signature with the hardware tokens reads its programs from the port alone";
    outcome = uefi_image.dependencies.tokens.hardware_token.element.port.key;
    expectation = "flavors.(flavor).security.tokens.hardware_token";
  }
  {
    name = "a signature with the hardware tokens refuses a flavor without such a token";
    outcome = map error_finding absence_errors;
    expectation = [ "none in tokens.hardware_token" ];
  }
  {
    name = "a signature with the hardware tokens of every flavor and a signer has no error";
    outcome =
      (yielded_outcome token_dependencies {
        hardware_tokens = true;
        signer = card_signer;
      }).errors;
    expectation = [ ];
  }
  {
    name = "an image without the store verifies a signature with gpg";
    outcome = map baseNameOf interface.verification.programs;
    expectation = [ "gpg" ];
  }
  {
    name = "in a machine that QEMU emulates, the signature offers its removal";
    outcome = interface.realization.emulation;
    expectation = [ { removal = true; } ];
  }
]
