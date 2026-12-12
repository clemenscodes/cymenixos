{ packages, process }:
{
  certificates,
  digests,
  exchange_keys,
  platform_key,
  efi_loader ? null,
  predecessors ? [ "activation" ],
}:
let
  inherit (packages)
    coreutils
    e2fsprogs
    efitools
    lib
    openssl
    runCommand
    sbsigntool
    writeShellApplication
    ;
  inherit (lib)
    concatMapStrings
    escapeShellArg
    optionalString
    optionals
    ;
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
  database_guid = "d719b2cb-3d3a-4596-a3bc-dad00e67656f";
  enrollment_program = writeShellApplication {
    name = "key-enrollment";
    runtimeInputs = [
      coreutils
      e2fsprogs
      efitools
      openssl
      sbsigntool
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
      ${optionalString (efi_loader != null) ''
        loader_presence=""
        for certificate in ${
          concatMapStrings (file: "${escapeShellArg file} ") certificates
        }; do
          if sbverify --cert "$certificate" ${escapeShellArg efi_loader} > /dev/null 2>&1; then
            loader_presence=yes
          fi
        done
        if [ -z "$loader_presence" ]; then
          echo "error: key-enrollment: no certificate of db verifies ${efi_loader}," \
            "so the firmware would refuse its own start; nothing is written" >&2
          exit 1
        fi
      ''}
      echo "key-enrollment: the firmware is in Setup Mode, so db, KEK and PK are written" >&2
      work_directory=$(mktemp --directory /run/key-enrollment.XXXXXX)
      release() {
        if [ -f "$work_directory/setup.key" ]; then
          shred --remove "$work_directory/setup.key"
        fi
        rm --recursive --force "$work_directory"
      }
      trap release EXIT
      openssl req -new -x509 -newkey rsa:2048 -nodes -subj /CN=setup -days 1 \
        -keyout "$work_directory/setup.key" -out "$work_directory/setup.pem"
      write_variable() {
        variable_name="$1"
        signature_list="$2"
        variable_guid="$3"
        variable_file=${variable_directory}/$variable_name-$variable_guid
        if [ -f "$variable_file" ]; then
          if tail --bytes +5 "$variable_file" | cmp --silent - "$signature_list"; then
            echo "key-enrollment: $variable_name already has the declared keys" >&2
            return 0
          fi
          chattr -i "$variable_file"
        fi
        timestamp=$(date --utc '+%Y-%m-%d %H:%M:%S')
        sign-efi-sig-list -t "$timestamp" -k "$work_directory/setup.key" \
          -c "$work_directory/setup.pem" "$variable_name" "$signature_list" \
          "$work_directory/$variable_name.auth" > /dev/null
        efi-updatevar -f "$work_directory/$variable_name.auth" "$variable_name"
      }
      write_variable db ${database} ${database_guid}
      write_variable KEK ${exchange} ${global_guid}
      write_variable PK ${platform} ${global_guid}
      echo "key-enrollment: db, KEK and PK are written, the firmware left Setup Mode" >&2
    '';
  };
in
{
  steps = optionals (platform_key != null) [
    (program_step "key_enrollment" "${enrollment_program}/bin/key-enrollment" [ ]
      predecessors
    )
  ];
}
