{
  gnupg,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "test-card";
  dontUnpack = true;
  nativeBuildInputs = [ gnupg ];
  buildPhase = ''
    export GNUPGHOME="$PWD/gnupg"
    mkdir --mode 0700 "$GNUPGHOME"
    gpg --batch --passphrase "" --quick-generate-key "test card" rsa2048 sign never
    gpg --batch --export > card_public.gpg
    gpg --batch --armor --export-secret-keys > card_secret.asc
    gpgconf --kill all
  '';
  installPhase = ''
    install -D --mode 0444 card_public.gpg "$out/card_public.gpg"
    install -D --mode 0444 card_secret.asc "$out/card_secret.asc"
  '';
}
