{
  callPackage,
  coreutils,
  gawk,
  gnugrep,
  gnupg,
  gnused,
  opensc,
  openssl,
  osslsigncode,
  p11-kit,
  pkcs11-provider,
  pkgs,
  util-linux,
  writeShellApplication,
  writeText,
  yubico-piv-tool,
}: let
  adapters = ../../../src/adapter;
  providerTemplate = writeText "openssl-pkcs11.cnf" ''
    openssl_conf = openssl_init
    [openssl_init]
    providers = provider_section
    [provider_section]
    default = default_section
    pkcs11 = pkcs11_section
    [default_section]
    activate = 1
    [pkcs11_section]
    module = ${pkcs11-provider}/lib/ossl-modules/pkcs11.so
    pkcs11-module-path = @module@
    pkcs11-module-token-pin = file:@pin@
    pkcs11-module-cache-pins = cache
    activate = 1
  '';
  cardProgram = writeShellApplication {
    name = "yubikey_image_signature";
    runtimeInputs = [coreutils gawk gnugrep gnupg gnused opensc openssl osslsigncode util-linux];
    runtimeEnv = {
      CARD_MODULE = "${yubico-piv-tool}/lib/libykcs11.so";
      CARD_CLIENT_MODULE = "${p11-kit}/lib/pkcs11/p11-kit-client.so";
      PROVIDER_TEMPLATE = providerTemplate;
    };
    text = builtins.readFile (adapters + "/flavors/security/tokens/hardware_token/yubikey/image_signature.sh");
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
    };
  };
in
  signing.image
