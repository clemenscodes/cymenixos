{
  packages,
  process,
}:
{
  settings,
  boot_directory,
  menu_directory,
  efi_signer ? null,
}:
let
  inherit (packages)
    coreutils
    findutils
    gnupg
    lib
    pinentry-curses
    sbsigntool
    writeShellApplication
    ;
  inherit (lib)
    concatMapStringsSep
    escapeShellArg
    optionals
    optionalString
    ;
  inherit (process) program_step;
  home = "/run/cymenixos/signature";
  signer_flag = optionalString (
    settings != null && settings.signer != null
  ) "--local-user ${escapeShellArg settings.signer} ";
  key_imports = concatMapStringsSep "\n" (
    key: "gpg --batch --quiet --import ${escapeShellArg key}"
  ) (if settings == null then [ ] else settings.public_keys);
  engine_flag = optionalString (
    efi_signer != null && efi_signer.engine != null
  ) "--engine ${escapeShellArg efi_signer.engine} ";
  efi_text = optionalString (efi_signer != null) ''
    find "$root${boot_directory}" -type f ! -name '*.sig' -print0 |
      while IFS= read -r -d "" file; do
        if [ "$(head --bytes 2 "$file")" != MZ ]; then
          continue
        fi
        if sbverify --cert ${escapeShellArg efi_signer.certificate} "$file" > /dev/null; then
          continue
        fi
        sbsign ${engine_flag}--key ${escapeShellArg efi_signer.key} \
          --cert ${escapeShellArg efi_signer.certificate} --output "$file.signed" "$file"
        chmod --reference="$file" "$file.signed"
        mv "$file.signed" "$file"
      done
  '';
  signature_program = writeShellApplication {
    name = "boot-signature";
    runtimeInputs = [
      coreutils
      findutils
      gnupg
      sbsigntool
    ];
    text = ''
      root="$1"
      export GNUPGHOME=${home}
      release() {
        gpgconf --kill all
        rm --recursive --force "$GNUPGHOME"
      }
      trap release EXIT
      rm --recursive --force "$GNUPGHOME"
      mkdir --parents "$(dirname "$GNUPGHOME")"
      mkdir --mode 0700 "$GNUPGHOME"
      echo "pinentry-program ${pinentry-curses}/bin/pinentry-curses" > "$GNUPGHOME/gpg-agent.conf"
      printf 'disable-ccid\npcsc-shared\n' > "$GNUPGHOME/scdaemon.conf"
      if tty_path=$(tty); then
        export GPG_TTY="$tty_path"
      fi
      ${key_imports}
      gpg --batch --card-status > "$GNUPGHOME/card"
      ${efi_text}      for directory in "$root${boot_directory}" "$root${menu_directory}"; do
        if [ ! -d "$directory" ]; then
          continue
        fi
        find "$directory" -type f -name '*.sig' -print0 |
          while IFS= read -r -d "" signature; do
            if [ ! -e "''${signature%.sig}" ]; then
              rm "$signature"
            fi
          done
        find "$directory" -type f ! -name '*.sig' -print0 |
          while IFS= read -r -d "" file; do
            if [ ! -e "$file.sig" ] || [ "$file" -nt "$file.sig" ]; then
              gpg --batch --yes ${signer_flag}--detach-sign --output "$file.sig" "$file"
            fi
          done
      done
    '';
  };
in
{
  steps = optionals (settings != null) [
    (program_step "boot_signature" "${signature_program}/bin/boot-signature"
      [ "" ]
      [
        "activation"
      ]
    )
  ];
}
