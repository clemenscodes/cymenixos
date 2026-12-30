{
  callPackage,
  hidapi,
  lib,
  pkg-config,
  python3,
  repository_path,
  stdenv,
}:
let
  inherit (lib) getExe;
  package = "src/adapter/flavors/hardware/peripherals/lighting/openrgb/package";
in
stdenv.mkDerivation {
  name = "silent_device";
  src = ./.;
  nativeBuildInputs = [
    pkg-config
    python3
  ];
  buildInputs = [ hidapi ];
  env.OPENRGB = getExe (callPackage (repository_path package) { });
  buildPhase = ''
    runHook preBuild
    $CC -Wall -Wextra -Werror -fPIC -shared -D_GNU_SOURCE \
      $(pkg-config --cflags hidapi-hidraw) -I${hidapi}/include \
      simulated_device.c -o simulated_device.so
    SIMULATED_DEVICE="$PWD/simulated_device.so" python3 silent_device.py
    runHook postBuild
  '';
  installPhase = ''
    touch "$out"
  '';
}
