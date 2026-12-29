{
  callPackage,
  coreutils,
  efitools,
  gawk,
  gnugrep,
  gnupg,
  gnused,
  opensc,
  openssl,
  osslsigncode,
  pkcs11-provider,
  sbsigntool,
  util-linux,
  writeShellApplication,
  writeText,
  yubico-piv-tool,
  card_module,
  card_client_module,
}:
let
  inherit (builtins) concatStringsSep readFile;
  provider_template = writeText "openssl-pkcs11.cnf" ''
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
    pkcs11-module-token-pin = file:/dev/fd/3
    pkcs11-module-cache-pins = cache
    activate = 1
  '';
in
writeShellApplication {
  name = "yubikey_image_signature";
  runtimeInputs = [
    coreutils
    efitools
    gawk
    gnugrep
    gnupg
    gnused
    opensc
    openssl
    osslsigncode
    sbsigntool
    util-linux
    yubico-piv-tool
    (callPackage ./token_login { })
  ];
  runtimeEnv = {
    CARD_MODULE = card_module;
    CARD_CLIENT_MODULE = card_client_module;
    PROVIDER_TEMPLATE = provider_template;
  };
  text = concatStringsSep "" [
    (readFile ../../../card_windows/windows.sh)
    (readFile ./signature.sh)
  ];
}
