{ cymenixos, ... }:
let
  inherit (cymenixos.packages)
    callPackage
    linkFarm
    tpm2-pkcs11
    tpm2-tools
    tpm2-tss
    ;
  inherit (cymenixos) adapter ports;
  inherit (cymenixos.linux) firmware_attempt firmware_variable;
  transmission_interface = "device:/dev/tpmrm0";
  session_variable = name: {
    inherit name;
    value = transmission_interface;
  };
  state_directory = path: { inherit path; };
  slot_count = 8;
  prediction = callPackage ./prediction { };
  verification = callPackage ./verification { inherit prediction; };
  sealing_program = callPackage ./sealing { inherit prediction slot_count; };
  tpm2_command = linkFarm "tpm2-command" [
    {
      name = "bin/tpm2";
      path = "${tpm2-tools}/bin/.tpm2-wrapped";
    }
  ];
  unsealing_program = callPackage ./unsealing {
    inherit
      firmware_attempt
      firmware_variable
      slot_count
      tpm2_command
      ;
  };
  sealing = {
    program = "${sealing_program}/bin/measurement-sealing";
    verification = "${verification}/bin/measurement-verification";
  };
  unsealing = {
    program = "${unsealing_program}";
    contents = [
      "${unsealing_program}"
      "${tpm2_command}"
      "${tpm2-tss}/lib/libtss2-tcti-device.so.0"
    ];
    modules = [ "efivarfs" ];
  };
in
adapter {
  port = ports.flavors.security.trusted_platform_module;
  name = "tpm2_tss";
  kernel_interfaces = [ "linux" ];
  realizations = [ "root" ];
  required_realizations = [ "root" ];
  implementation = _: {
    interface = {
      inherit sealing unsealing;
      realization.root = [
        {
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
        }
      ];
    };
  };
}
