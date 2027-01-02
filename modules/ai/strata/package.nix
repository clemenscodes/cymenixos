{
  lib,
  fetchFromGitHub,
  cmake,
  ninja,
  python3,
  cudaPackages_13_0,
  autoAddDriverRunpath,
  addDriverRunpath,
  cudaArchitectures ? ["120"],
  geometry ? "flash_next",
}: let
  cudaPackages = cudaPackages_13_0;
  version = "0.1.101";
  python = python3.withPackages (ps: with ps; [numpy jinja2 regex pyyaml tqdm requests pillow psutil zstandard]);
in
  cudaPackages.backendStdenv.mkDerivation {
    pname = "strata";
    inherit version;

    src = fetchFromGitHub {
      owner = "Niko1221";
      repo = "Strata";
      rev = "3a78c82f1db91b6caccec3d5a8b0a4a284372aa0";
      hash = "sha256-u3WBWG3Se59PzFZBmrz0DJoHCJvEdBcX5we4Ii1i+IA=";
    };

    postPatch = ''
      substituteInPlace terminal/serve/telemetry.py \
        --replace-fail '["libnvidia-ml.so.1", "libnvidia-ml.so"]' \
                       '["${addDriverRunpath.driverLink}/lib/libnvidia-ml.so.1", "libnvidia-ml.so.1", "libnvidia-ml.so"]'
    '';

    cmakeDir = "../engine";

    nativeBuildInputs = [
      cmake
      ninja
      cudaPackages.cuda_nvcc
      autoAddDriverRunpath
    ];

    buildInputs = with cudaPackages; [
      cuda_cudart
      cuda_cccl
      libcublas
    ];

    cmakeFlags = [
      "-DSTRATA_ENABLE_CUDA=ON"
      "-DSTRATA_BUILD_TESTS=OFF"
      "-DSTRATA_Q6K_EXPERTS=ON"
      "-DSTRATA_GEOMETRY=${geometry}"
      "-DCMAKE_CUDA_ARCHITECTURES=${lib.concatStringsSep ";" cudaArchitectures}"
    ];

    ninjaFlags = ["strata"];

    installPhase = ''
      runHook preInstall
      share=$out/share/strata
      mkdir -p $share/engine/third_party $out/bin
      cp -r ../terminal $share/
      cp -r ../engine/third_party/strata-gguf-py $share/engine/third_party/
      install -Dm755 strata $share/engine/strata
      echo '{"source": "nix", "version": "${version}", "archs": [${lib.concatStringsSep ", " cudaArchitectures}]}' \
        > $share/engine/BUILD.json
      ln -s ${python}/bin/python $out/bin/strata-python
      runHook postInstall
    '';

    passthru = {inherit python geometry;};

    meta = {
      description = "Runs Qwen3.8-Flash-Next on one GPU plus system RAM";
      homepage = "https://github.com/Niko1221/Strata";
      license = lib.licenses.mit;
      platforms = ["x86_64-linux"];
    };
  }
