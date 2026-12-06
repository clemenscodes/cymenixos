final: pkgs: {
  tongo = pkgs.rustPlatform.buildRustPackage rec {
    pname = "tongo";
    version = "v0.15.1";
    src = pkgs.fetchFromGitHub {
      owner = "drewzemke";
      repo = "tongo";
      rev = version;
      hash = "sha256-Sn1bYBBjOqORed1m0x+oxQXKSh37/+kukNIIdgoxQrk=";
    };
    cargoHash = "sha256-txIdI2vnSTwGZLqJ4pxjBApx0O7m7l61P18ZxbecqnA=";
  };
}
