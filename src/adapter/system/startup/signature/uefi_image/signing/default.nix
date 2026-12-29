{ packages }:
{
  signer,
  certificates,
  token_signature,
}:
let
  inherit (packages)
    coreutils
    lib
    sbsigntool
    writeShellApplication
    ;
  inherit (lib)
    concatMap
    escapeShellArg
    escapeShellArgs
    optionalString
    ;
  token_presence = token_signature != null;
  certificate_options = concatMap (certificate: [
    "--certificate"
    certificate
  ]) (token_signature.certificates or [ ]);
  signer_key = escapeShellArg signer.key;
  signer_certificate = escapeShellArg signer.certificate;
  engine_flag = optionalString (
    signer != null && signer.engine != null
  ) "--engine ${escapeShellArg signer.engine} ";
  pending_text = ''
    verifying_certificates=(${
      escapeShellArgs ([ signer.certificate ] ++ certificates)
    })
    efi_directory=/run/cymenixos/signature/efi
    rm --recursive --force "$efi_directory"
    install --directory --mode 0700 "$efi_directory"
    trap 'rm --recursive --force "$efi_directory"' EXIT
    efi_pending="$efi_directory/pending"
    : > "$efi_pending"
    printf '%s\0' "$@" |
      while IFS= read -r -d "" file; do
        if [ "$(head --bytes 2 "$file")" != MZ ]; then
          continue
        fi
        verified=0
        for certificate in "''${verifying_certificates[@]}"; do
          if sbverify --cert "$certificate" "$file" > /dev/null; then
            verified=1
          fi
        done
        if [ "$verified" -eq 0 ]; then
          printf '%s\0' "$file" >> "$efi_pending"
        fi
      done
  '';
  token_text = ''
    token_programs=(${escapeShellArgs token_signature.image_programs})
    certificate_options=(${escapeShellArgs certificate_options})
    mapfile -d "" pending_files < "$efi_pending"
    if [ "''${#pending_files[@]}" -gt 0 ]; then
      token_winner=""
      for token_program in "''${token_programs[@]}"; do
        if "$token_program" --key ${signer_key} "''${certificate_options[@]}" \
          -- "''${pending_files[@]}"; then
          token_winner="$token_program"
          break
        fi
      done
      if [ -z "$token_winner" ]; then
        echo "error: efi-signature: no hardware token signed the programs of EFI" >&2
        exit 1
      fi
    fi
    rm --recursive --force "$efi_directory"
  '';
  key_text = ''
    while IFS= read -r -d "" file; do
      sbsign ${engine_flag}--key ${signer_key} --cert ${signer_certificate} \
        --output "$file.signed" "$file"
      chmod --reference="$file" "$file.signed"
      mv "$file.signed" "$file"
    done < "$efi_pending"
    rm --recursive --force "$efi_directory"
  '';
  signing_text = if token_presence then token_text else key_text;
  file_text = ''
    token_programs=(${escapeShellArgs token_signature.file_programs})
    for token_program in "''${token_programs[@]}"; do
      if "$token_program" "$@"; then
        exit 0
      fi
    done
    echo "error: boot-signature: no hardware token signed the boot files" >&2
    exit 1
  '';
  image_program = writeShellApplication {
    name = "efi-signature";
    runtimeInputs = [
      coreutils
      sbsigntool
    ];
    text = pending_text + signing_text;
  };
  file_program = writeShellApplication {
    name = "boot-signature";
    text = file_text;
  };
in
{
  image = if signer == null then null else "${image_program}/bin/efi-signature";
  file = if token_presence then "${file_program}/bin/boot-signature" else null;
}
