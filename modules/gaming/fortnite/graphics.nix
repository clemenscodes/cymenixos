{
  fetchurl,
  linuxPackages,
  stdenvNoCC,
  zstd,
}: let
  driver = linuxPackages.nvidiaPackages.mkDriver {
    version = "620.85.02";
    sha256_64bit = "sha256-fk2KHmkMo9S5vVZQ0ZRQuGTvlw600Kizp038uEOV5TQ=";
    openSha256 = "";
    settingsSha256 = "sha256-FNI2CPrH4Bwde4lHH4jiR8veuZLkz9mzJqnYfRRkMws=";
    persistencedSha256 = "sha256-VpnStvOPKS7teaUY3enObBuDSaS4F1p71ZyXBV8T8as=";
  };
  signedModules = stdenvNoCC.mkDerivation {
    pname = "linux-cachyos-eac-nvidia-open";
    version = "7.3.7-3";
    src = fetchurl {
      url = "https://archive.cachyos.org/archive/cachyos/linux-cachyos-eac-nvidia-open-7.3.7-3-x86_64.pkg.tar.zst";
      hash = "sha256-3/l5p9AWC3tlnOW2xQ3ph7cXsAZ+ZGPOTxk/2hcqjfA=";
    };
    dontUnpack = true;
    dontFixup = true;
    nativeBuildInputs = [zstd];
    installPhase = ''
      mkdir unpacked
      zstd --decompress --stdout "$src" | tar --extract --directory unpacked
      mkdir --parents "$out/lib"
      cp --recursive unpacked/usr/lib/modules "$out/lib/modules"
    '';
  };
in
  driver.overrideAttrs (old: {
    passthru = old.passthru // {open = signedModules;};
  })
