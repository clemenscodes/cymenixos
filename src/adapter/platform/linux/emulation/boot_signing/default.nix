{
  coreutils,
  findutils,
  gnupg,
  writeShellApplication,
  card_secret,
}:
writeShellApplication {
  name = "boot-signing";
  runtimeInputs = [
    coreutils
    findutils
    gnupg
  ];
  text = ''
    root="$1"
    GNUPGHOME=$(mktemp --directory)
    export GNUPGHOME
    gpg --batch --quiet --import ${card_secret}
    find "$root/boot" -type f ! -name '*.sig' -print0 |
      while IFS= read -r -d "" file; do
        gpg --batch --yes --detach-sign --output "$file.sig" "$file"
      done
    gpgconf --kill all
    rm --recursive --force "$GNUPGHOME"
  '';
}
