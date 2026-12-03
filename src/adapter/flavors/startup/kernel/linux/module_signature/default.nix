{
  bash,
  coreutils,
  findutils,
  gawk,
  kernel,
  modules,
  openssl,
  runCommand,
  xz,
}:
let
  build_directory = "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build";
in
runCommand "linux-modules-signature-${kernel.modDirVersion}"
  {
    nativeBuildInputs = [
      bash
      coreutils
      findutils
      gawk
      openssl
      xz
    ];
    module_tree = "${modules}";
    module_version = kernel.modDirVersion;
    key_configuration = ./key_configuration.cnf;
    sign_program = "${build_directory}/scripts/sign-file";
    signature_script = ./signature.sh;
  }
  ''
    bash "$signature_script"
  ''
