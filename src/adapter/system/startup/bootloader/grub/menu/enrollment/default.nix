{ packages, process }:
{
  certificates,
  digests,
  exchange_keys,
  platform_key,
  efi_loader ? null,
}:
let
  inherit (packages)
    callPackage
    coreutils
    e2fsprogs
    efitools
    lib
    openssl
    sbsigntool
    writeShellApplication
    ;
  inherit (lib)
    concatMapStrings
    escapeShellArg
    optionalString
    optionals
    ;
  inherit (process) invocation;
  owner = "6f1c3b8e-2d4a-4e5b-9c7d-0a8e1f2b3c4d";
  certificate_lists =
    list_name: files:
    callPackage ./certificate_list { inherit list_name owner files; };
  digest_list = callPackage ./digest_list { inherit owner digests; };
  database = callPackage ./signature_database {
    certificate_list = certificate_lists "certificates" certificates;
    inherit digest_list;
  };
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
        verification_texts=""
        for certificate in ${
          concatMapStrings (file: "${escapeShellArg file} ") certificates
        }; do
          if verification_text=$(sbverify --cert "$certificate" ${escapeShellArg efi_loader} 2>&1)
          then
            loader_presence=yes
          else
            verification_texts="$verification_texts $certificate: $verification_text"
          fi
        done
        if [ -z "$loader_presence" ]; then
          echo "error: key-enrollment: no certificate of db verifies ${efi_loader}," \
            "so the firmware would refuse its own start; nothing is written:" \
            "$verification_texts" >&2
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
  invocations = optionals (platform_key != null) [
    (invocation "${enrollment_program}/bin/key-enrollment" [ ])
  ];
}
