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
  forwarded_socket_name = "S.gpg-agent.remote";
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
      forwarded_socket=""
      agent_socket=""
      release() {
        if [ -n "$agent_socket" ]; then
          rm --force "$agent_socket"
        else
          gpgconf --kill all
        fi
        rm --recursive --force "$GNUPGHOME"
      }
      trap release EXIT
      rm --recursive --force "$GNUPGHOME"
      mkdir --parents "$(dirname "$GNUPGHOME")"
      mkdir --mode 0700 "$GNUPGHOME"
      printf 'pinentry-program %s\nallow-loopback-pinentry\n' \
        ${pinentry-curses}/bin/pinentry-curses > "$GNUPGHOME/gpg-agent.conf"
      printf 'disable-ccid\npcsc-shared\n' > "$GNUPGHOME/scdaemon.conf"
      if tty_path=$(tty); then
        export GPG_TTY="$tty_path"
      fi
      ${key_imports}
      card_pin=""
      if gpg --batch --card-status > "$GNUPGHOME/card"; then
        if [ -n "''${GPG_TTY-}" ]; then
          printf 'PIN of the card for the boot files: ' > "$GPG_TTY"
          stty -echo < "$GPG_TTY"
          IFS= read -r card_pin < "$GPG_TTY"
          stty echo < "$GPG_TTY"
          printf '\n' > "$GPG_TTY"
        fi
      else
        socket_candidate="/run/user/''${SUDO_UID-0}/gnupg/${forwarded_socket_name}"
        if [ -S "$socket_candidate" ]; then
          if gpg-connect-agent --no-autostart --raw-socket "$socket_candidate" \
            /bye > /dev/null; then
            forwarded_socket="$socket_candidate"
          fi
        fi
        if [ -z "$forwarded_socket" ]; then
          echo "error: boot-signature: no card here and no forwarded agent" >&2
          exit 1
        fi
        gpgconf --kill all
        agent_socket=$(gpgconf --list-dirs agent-socket)
        mkdir --parents "$(dirname "$agent_socket")"
        ln --symbolic --force "$forwarded_socket" "$agent_socket"
        echo "boot-signature: signing through $forwarded_socket" >&2
      fi
      sign_file() {
        if [ -n "$forwarded_socket" ]; then
          gpg --batch --yes --no-autostart \
            ${signer_flag}--detach-sign --output "$1.sig" "$1"
        elif [ -n "$card_pin" ]; then
          printf '%s' "$card_pin" |
            gpg --batch --yes --pinentry-mode loopback --passphrase-fd 0 \
              ${signer_flag}--detach-sign --output "$1.sig" "$1"
        else
          gpg --batch --yes ${signer_flag}--detach-sign --output "$1.sig" "$1"
        fi
      }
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
              sign_file "$file"
            fi
          done
      done
    '';
  };
in
{
  program = signature_program;
  steps = optionals (settings != null) [
    (program_step "boot_signature" "${signature_program}/bin/boot-signature"
      [ "" ]
      [
        "activation"
      ]
    )
  ];
}
