{
  packages,
  process,
}:
{
  settings,
  boot_directory,
  menu_directory,
}:
let
  inherit (packages)
    coreutils
    findutils
    gnupg
    lib
    writeShellApplication
    ;
  inherit (lib) escapeShellArg optionals optionalString;
  inherit (process) program_step;
  signer_flag = optionalString (
    settings != null && settings.signer != null
  ) "--local-user ${escapeShellArg settings.signer} ";
  signature_program = writeShellApplication {
    name = "boot-signature";
    runtimeInputs = [
      coreutils
      findutils
      gnupg
    ];
    text = ''
      root="$1"
      export GNUPGHOME=${
        escapeShellArg (if settings == null then "" else settings.home)
      }
      for directory in "$root${boot_directory}" "$root${menu_directory}"; do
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
