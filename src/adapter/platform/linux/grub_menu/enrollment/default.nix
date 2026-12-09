{ packages, process }:
{
  certificates,
  digests,
  exchange_keys,
  platform_key,
}:
let
  inherit (packages)
    coreutils
    efitools
    lib
    runCommand
    writeShellApplication
    ;
  inherit (lib) concatMapStrings escapeShellArg optionals;
  inherit (process) program_step;
  owner = "6f1c3b8e-2d4a-4e5b-9c7d-0a8e1f2b3c4d";
  certificate_lists =
    name: files:
    runCommand "${name}.esl" { nativeBuildInputs = [ efitools ]; } ''
      : > "$out"
      ${concatMapStrings (file: ''
        cert-to-efi-sig-list -g ${owner} ${escapeShellArg file} entry.esl
        cat entry.esl >> "$out"
      '') files}
    '';
  digest_list = runCommand "digests.esl" { } ''
    : > "$out"
    ${concatMapStrings (digest: ''
      digest_bytes=$(printf '%s' ${escapeShellArg digest} | sed 's/../\\x&/g')
      owner_hex=$(printf '%s' ${owner} | tr -d -)
      owner_bytes=""
      for position in 6 4 2 0 10 8 14 12 16 18 20 22 24 26 28 30; do
        owner_bytes="$owner_bytes\\x''${owner_hex:$position:2}"
      done
      {
        printf '\x26\x16\xc4\xc1\x4c\x50\x92\x40\xac\xa9\x41\xf9\x36\x93\x43\x28'
        printf '\x4c\x00\x00\x00\x00\x00\x00\x00\x30\x00\x00\x00'
        printf '%b' "$owner_bytes"
        printf '%b' "$digest_bytes"
      } >> "$out"
    '') digests}
  '';
  database = runCommand "db.esl" { } ''
    cat ${certificate_lists "certificates" certificates} ${digest_list} > "$out"
  '';
  exchange = certificate_lists "exchange-keys" exchange_keys;
  platform = certificate_lists "platform-key" [ platform_key ];
  variable_directory = "/sys/firmware/efi/efivars";
  global_guid = "8be4df61-93ca-11d2-aa0d-00e098032b8c";
  enrollment_program = writeShellApplication {
    name = "key-enrollment";
    runtimeInputs = [
      coreutils
      efitools
    ];
    text = ''
      setup_variable=${variable_directory}/SetupMode-${global_guid}
      if [ ! -f "$setup_variable" ]; then
        exit 0
      fi
      setup_mode=$(od --skip-bytes 4 --read-bytes 1 --format u1 --address-radix n \
        "$setup_variable" | tr -d ' ')
      if [ "$setup_mode" != 1 ]; then
        exit 0
      fi
      echo "key-enrollment: the firmware is in Setup Mode, so db, KEK and PK are written" >&2
      efi-updatevar -f ${database} db
      efi-updatevar -f ${exchange} KEK
      efi-updatevar -f ${platform} PK
      echo "key-enrollment: db, KEK and PK are written, the firmware left Setup Mode" >&2
    '';
  };
in
{
  steps = optionals (platform_key != null) [
    (program_step "key_enrollment" "${enrollment_program}/bin/key-enrollment"
      [ ]
      [
        "activation"
      ]
    )
  ];
}
