{
  board_image,
  busybox,
  callPackage,
  cbfstool,
  coreutils,
  cryptsetup,
  gnugrep,
  lib,
  pkgsStatic,
  stdenvNoCC,
  unlocking,
  writeText,
  cymenixos,
}:
let
  inherit (cymenixos) authentication;
  foreign_code = ../flash_protection/foreign_code;
  configuration = callPackage ../flash_protection/board_configuration {
    configuration_source = foreign_code + "/w541_configuration";
  };
  board = callPackage board_image { inherit configuration; };
  firmware = import (unlocking + "/factors/firmware") { inherit cymenixos; };
  firmware_factor =
    (firmware.implementation {
      settings = {
        image = "/dev/mtd0";
        modules = [ ];
      };
    }).interface;
  measurement = writeText "firmware-measurement" firmware_factor.key.measurement;
  volume = import (unlocking + "/cryptsetup") { inherit cymenixos; };
  inherit
    ((volume.implementation {
      node = {
        policy = authentication.conjunction [
          (authentication.factor "phrase")
          (authentication.factor "card")
          (authentication.factor "flash")
        ];
        recovery = null;
      };
      settings = {
        format = {
          version = "luks2";
          cipher = "aes-xts-plain64";
          hash = "sha512";
          key = {
            size = 512;
            derivation = "argon2id";
          };
          identifier = null;
        };
        cipher_modules = [ ];
        discard_requests = false;
      };
      dependencies = {
        factors = {
          phrase.key = {
            origin = "console";
            path = null;
          };
          card = {
            key = {
              origin = "card";
              path = null;
              relying_party = "check";
              salt = "salt";
              modules = [ ];
            };
            assertion = {
              challenge = "check salt\n";
              text = "";
              contents = [ ];
              programs = [ ];
            };
          };
          flash = firmware_factor;
        };
        realizations.unlocking = [ ];
      };
    }).interface
    )
    installation
    ;
  shells = [
    "bash"
    "${busybox}/bin/busybox sh"
    "${pkgsStatic.busybox}/bin/busybox sh"
  ];
  shell_arguments = map lib.escapeShellArg shells;
in
stdenvNoCC.mkDerivation {
  name = "flash_measurement";
  dontUnpack = true;
  nativeBuildInputs = [
    cbfstool
    coreutils
    cryptsetup
    gnugrep
  ];
  buildPhase = ''
    runHook preBuild
    cp ${board} image.rom
    chmod u+w image.rom
    dd if=${foreign_code + "/w541_descriptor"} of=image.rom conv=notrunc status=none
    bash ${./regions.sh} ${measurement} image.rom ${lib.concatStringsSep " " shell_arguments}
    bash ${./slots.sh} ${measurement} image.rom ${installation.creation} \
      ${installation.enrollment.addition} ${installation.enrollment.removal}
    runHook postBuild
  '';
  installPhase = ''
    touch "$out"
  '';
}
