{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages)
    tpm2-pkcs11
    tpm2-tools
    tpm2-tss
    ;
  inherit (core.module_system) adapter contribution;
  transmission_interface = "device:/dev/tpmrm0";
  session_variable = name: {
    inherit name;
    value = transmission_interface;
  };
  state_directory = path: { inherit path; };
in
adapter {
  port = ports.flavors.security.trusted_platform_module;
  name = "tpm2_tss";
  receivers = [ ports.flavors.base.hierarchy ];
  implementation = _: {
    contributions = [
      (contribution ports.flavors.base.hierarchy {
        programs = [
          tpm2-tss
          tpm2-tools
          tpm2-pkcs11.out
          tpm2-pkcs11.bin
        ];
        configuration_files = [
          {
            path = "/etc/tpm2-tss/fapi-config.json";
            source = "${./foreign_code/fapi-config.json}";
          }
          {
            path = "/etc/tpm2-tss/fapi-profiles";
            source = "${tpm2-tss}/etc/tpm2-tss/fapi-profiles";
          }
        ];
        directories = map state_directory [
          "/var/lib/tpm2-tss/system/keystore"
          "/run/tpm2-tss/eventlog"
        ];
        session_variables = map session_variable [
          "TPM2TOOLS_TCTI"
          "TPM2_PKCS11_TCTI"
        ];
      })
    ];
  };
}
