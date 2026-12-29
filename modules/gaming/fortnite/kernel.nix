{
  callPackage,
  fetchurl,
  lib,
  linuxPackages,
  linuxPackagesFor,
  runCommand,
  stdenv,
  storage,
  zstd,
}: let
  signedKernel = callPackage ../../../src/adapter/flavors/startup/kernel/cachyos_eac/package {
    module_set_names = ["zfs"];
  };
  baseVersion = lib.head (lib.splitString "-" signedKernel.version);
  headers = fetchurl {
    url = "https://archive.cachyos.org/archive/cachyos/linux-cachyos-eac-headers-7.3.7-3-x86_64.pkg.tar.zst";
    hash = "sha256-ti47O9YNXcJ2No9Z6FB6GKnHRYm3Id+Hf8iPH+nbyF8=";
  };
  configfile = runCommand "linux-cachyos-eac-config" {nativeBuildInputs = [zstd];} ''
    zstd --decompress --stdout ${headers} |
      tar --extract --to-stdout usr/lib/modules/${signedKernel.release}/build/.config > "$out"
  '';
  kernelConfig = {
    isSet = _: true;
    isYes = _: true;
    isNo = _: false;
    isModule = _: true;
    isEnabled = _: true;
    isDisabled = _: false;
  };
  kernel = {
    features ? {ia32Emulation = true;},
    kernelPatches ? [],
    randstructSeed ? "",
  }:
    signedKernel.overrideAttrs (old: {
      passthru =
        old.passthru
        // {
          inherit baseVersion configfile stdenv;
          modDirVersion = old.passthru.release;
          kernelOlder = lib.versionOlder baseVersion;
          kernelAtLeast = lib.versionAtLeast baseVersion;
          config = kernelConfig;
          inherit features kernelPatches randstructSeed;
          target = "bzImage";
          buildDTBs = false;
          moduleMakeFlags = [];
          commonMakeFlags = [];
          isZen = false;
          isHardened = false;
          isLibre = false;
        };
    });
in
  (linuxPackagesFor (lib.makeOverridable kernel {})).extend (_: _: {
    inherit (linuxPackages) cpupower;
    ${storage.kernelModuleAttribute} = signedKernel // {inherit (storage) version;};
  })
