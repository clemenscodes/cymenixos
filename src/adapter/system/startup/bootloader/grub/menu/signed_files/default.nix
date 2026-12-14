{ packages, process }:
{
  settings,
  signing,
  boot_directory,
  menu_directory,
  image_signing ? null,
  efi_system_directory ? null,
  efi_driver_directory ? null,
}:
let
  inherit (packages)
    coreutils
    findutils
    lib
    writeShellApplication
    ;
  inherit (lib)
    concatMapStrings
    escapeShellArg
    optionalString
    optionals
    ;
  inherit (process) invocation;
  loader_text = optionalString (efi_system_directory != null) ''
    loader="$root${efi_system_directory}/EFI/BOOT/BOOTX64.EFI"
    if [ -f "$loader" ]; then
      printf '%s\0' "$loader"
    fi
  '';
  driver_text = optionalString (efi_driver_directory != null) ''
    driver_directory="$root${efi_driver_directory}"
    if [ -d "$driver_directory" ]; then
      find "$driver_directory" -type f -name '*.efi' -print0
    fi
  '';
  image_text = optionalString (image_signing != null) ''
    mapfile -d "" image_files < <(
      if [ -d "$root${boot_directory}" ]; then
        find "$root${boot_directory}" -type f ! -name '*.sig' -print0
      fi
      ${loader_text}${driver_text})
    if [ "''${#image_files[@]}" -gt 0 ]; then
      ${image_signing} "''${image_files[@]}"
    fi
  '';
  signer_presence = settings != null && settings.signer != null;
  signer_text = optionalString signer_presence "--signer ${escapeShellArg settings.signer} ";
  key_text =
    if settings == null then
      ""
    else
      concatMapStrings (
        key: "--public-key ${escapeShellArg key} "
      ) settings.public_keys;
  file_text = optionalString (settings != null) ''
    ${signing.file} ${signer_text}${key_text}--exclusion grubenv -- \
      "$root${boot_directory}" "$root${menu_directory}"
  '';
  program = writeShellApplication {
    name = "boot-signature-files";
    runtimeInputs = [
      coreutils
      findutils
    ];
    text = ''
      root="$1"
      ${image_text}${file_text}'';
  };
in
{
  invocations = optionals (settings != null || image_signing != null) [
    (invocation "${program}/bin/boot-signature-files" [ "" ])
  ];
}
