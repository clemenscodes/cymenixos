{ packages, process }:
{
  certificates,
  digests,
  exchange_keys,
  platform_key,
  platform_update ? null,
  efi_loader ? null,
}:
let
  inherit (builtins) readFile;
  inherit (packages)
    callPackage
    coreutils
    diffutils
    e2fsprogs
    efitools
    lib
    openssl
    sbsigntool
    writeShellApplication
    ;
  inherit (lib) optionals;
  inherit (process) invocation;
  inherit (import ../../../../../platform/linux/firmware_variable) global_guid;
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
  platform_list = certificate_lists "platform-key" [ platform_key ];
  platform_file =
    if platform_update == null then
      platform_list
    else
      callPackage ./platform_update {
        inherit platform_list platform_key;
        update_file = platform_update;
      };
  enrollment_program = writeShellApplication {
    name = "key-enrollment";
    runtimeInputs = [
      coreutils
      diffutils
      e2fsprogs
      efitools
      openssl
      sbsigntool
      (callPackage ./driver_digests { })
    ];
    text = ''
      global_guid=${global_guid}
    ''
    + readFile ./enrollment.sh;
  };
  arguments = [
    "${database}"
    "${exchange}"
    "${platform_file}"
    (if efi_loader == null then "" else efi_loader)
  ]
  ++ certificates;
in
{
  program = enrollment_program;
  inherit arguments;
  invocations = optionals (platform_key != null) [
    (invocation "${enrollment_program}/bin/key-enrollment" arguments)
  ];
}
