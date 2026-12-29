{
  lib,
  cmake,
  ninja,
  cudaPackages_13_0,
  autoAddDriverRunpath,
  strata,
  cudaArchitectures ? ["120"],
}: let
  cudaPackages = cudaPackages_13_0;
in
  cudaPackages.backendStdenv.mkDerivation {
    pname = "strata-vision";
    inherit (strata) version src;

    sourceRoot = "${strata.src.name}/tools/vision";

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
      "-DLLAMA_DIR=${strata.llamaCpp}"
      "-DSTRATA_VISION_CUDA=ON"
      "-DSTRATA_PORTABLE=ON"
      "-DCMAKE_CUDA_ARCHITECTURES=${lib.concatStringsSep ";" cudaArchitectures}"
    ];

    ninjaFlags = ["strata-vision"];

    installPhase = ''
      runHook preInstall
      install -Dm755 bin/strata-vision $out/bin/strata-vision
      runHook postInstall
    '';

    meta = {
      description = "Image encoder for Strata's multimodal path (llama.cpp mtmd)";
      homepage = "https://github.com/Niko1221/Strata";
      license = lib.licenses.mit;
      platforms = ["x86_64-linux"];
      mainProgram = "strata-vision";
    };
  }
