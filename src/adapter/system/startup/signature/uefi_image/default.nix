{ cymenixos, ... }:
let
  inherit (builtins) attrValues filter;
  inherit (cymenixos)
    adapter
    cost
    error
    packages
    ports
    structure
    type
    ;
  inherit (packages.lib) optional unique;
  inherit (ports.flavors.security) tokens;
  signing = import ./signing { inherit packages; };
  verification = packages.callPackage ./verification {
    inherit (cymenixos.linux) early_program;
  };
  signer = structure "uefi_image signer" {
    key = structure.field type.text { };
    certificate = structure.field type.text { };
    engine = structure.field (type.option type.text) { default = null; };
  };
  signing_settings = structure "uefi_image signing" {
    hardware_tokens = structure.field type.boolean { default = false; };
    signer = structure.field (type.option signer) { default = null; };
  };
  program_presence = program: program != null;
  token_programs =
    hardware_tokens: field:
    unique (
      filter program_presence (
        map (token: token.signature.${field}) (attrValues hardware_tokens)
      )
    );
  token_error = error.mismatch.type {
    path = [
      "signing"
      "hardware_tokens"
    ];
    expectation = "a hardware token whose interface states programs of signature";
    finding = "none in tokens.hardware_token";
  };
in
adapter {
  port = ports.system.startup.signature;
  name = "uefi_image";
  kernel_interfaces = [ "linux" ];
  realizations = [ "emulation" ];
  dependencies.tokens.hardware_token = type.map (
    type.adapter tokens.hardware_token
  );
  settings = structure "uefi_image" {
    image = structure.field (type.option type.text) {
      default = null;
      cost = cost.installation;
    };
    certificates = structure.list_field type.text;
    digests = structure.list_field type.text;
    exchange_keys = structure.list_field type.text;
    platform_key = structure.field (type.option type.text) { default = null; };
    platform_update = structure.field (type.option type.text) { default = null; };
    signing = structure.field signing_settings { default = { }; };
  };
  implementation =
    {
      settings,
      dependencies ? { },
      ...
    }:
    let
      inherit (settings.signing) hardware_tokens signer;
      stated_tokens = dependencies.tokens.hardware_token or { };
      image_programs = token_programs stated_tokens "image_program";
      file_programs = token_programs stated_tokens "file_program";
      token_signature =
        if hardware_tokens then { inherit image_programs file_programs; } else null;
      token_absence =
        file_programs == [ ] || (signer != null && image_programs == [ ]);
      programs = signing {
        inherit signer token_signature;
        inherit (settings) certificates;
      };
    in
    {
      interface = {
        inherit (settings)
          image
          certificates
          digests
          exchange_keys
          platform_key
          platform_update
          ;
        signing = {
          inherit (programs) image file;
        };
        verification = {
          inherit (verification) text programs;
        };
        realization.emulation = [ { removal = true; } ];
      };
      errors = optional (hardware_tokens && token_absence) token_error;
    };
}
