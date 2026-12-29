{
  callPackage,
  p11-kit,
  pkgs,
  yubico-piv-tool,
}: let
  adapters = ../../../src/adapter;
  cardProgram = callPackage (adapters + "/flavors/security/tokens/hardware_token/yubikey/image_signature") {
    card_module = "${yubico-piv-tool}/lib/libykcs11.so";
    card_client_module = "${p11-kit}/lib/pkcs11/p11-kit-client.so";
  };
  signing = import (adapters + "/system/startup/signature/uefi_image/signing") {packages = pkgs;} {
    signer = {
      key = "pkcs11:id=%02;type=private";
      certificate = "${./certificates/matcha_db.pem}";
      engine = null;
    };
    certificates = ["${./certificates/sequwitie_db.pem}" "${./certificates/cachyos_eac_ca.pem}"];
    token_signature = {
      image_programs = ["${cardProgram}/bin/yubikey_image_signature"];
      file_programs = [];
      certificates = ["${./certificates/matcha_db.pem}" "${./certificates/sequwitie_db.pem}"];
    };
  };
in
  signing.image
