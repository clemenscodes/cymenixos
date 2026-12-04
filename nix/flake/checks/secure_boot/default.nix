{
  OVMF,
  coreutils,
  e2fsprogs,
  findutils,
  gnupg,
  lib,
  machine_run,
  openssl,
  platform,
  python3Packages,
  runCommand,
  sbsigntool,
  util-linux,
  writeShellApplication,
}:
let
  card_public_key = "${../flash_rescue/foreign_code/card_public.gpg}";
  card_secret_key = "${../flash_rescue/foreign_code/card_secret.asc}";
  secure_firmware = OVMF.override { secureBoot = true; };
  owner_guid = "a0a1c1d5-8f23-4b0e-9a6e-5c1d7f0e2b31";
  key_store =
    runCommand "secure-boot-keys"
      {
        nativeBuildInputs = [
          openssl
          python3Packages.virt-firmware
        ];
      }
      ''
        mkdir "$out"
        cd "$out"
        for name in platform exchange first second foreign; do
          openssl req -new -x509 -newkey rsa:2048 -nodes -days 3650 -sha256 \
            -subj "/CN=cymenixos $name/" -keyout "$name.key" -out "$name.pem" 2> /dev/null
        done
        virt-fw-vars --input ${secure_firmware.fd}/FV/OVMF_VARS.fd --output own.fd \
          --set-pk ${owner_guid} platform.pem --add-kek ${owner_guid} exchange.pem \
          --add-db ${owner_guid} first.pem --add-db ${owner_guid} second.pem --secure-boot
        virt-fw-vars --input ${secure_firmware.fd}/FV/OVMF_VARS.fd --output foreign.fd \
          --set-pk ${owner_guid} platform.pem --add-kek ${owner_guid} exchange.pem \
          --add-db ${owner_guid} foreign.pem --secure-boot
      '';
  machine_settings = {
    hardware.firmware.platform.adapter = "uefi";
    startup.bootloader = {
      adapter = "grub_efi";
      adapters.grub_efi.signature.public_keys = [ card_public_key ];
    };
    storage.pools.system.firmware.adapter = "uefi";
  };
  signature_settings =
    signature:
    lib.optionalAttrs (signature != null) { startup.signature = signature; };
  secure_system =
    signature:
    lib.recursiveUpdate (lib.recursiveUpdate machine_run.system machine_settings) (
      signature_settings signature
    );
  secure_machine =
    signature:
    platform.machine {
      system = secure_system signature;
      flavors = {
        default_flavor = "console";
        console = machine_run.console_flavor;
      };
    };
  unsigned_tree =
    (machine_run.machine_outcome (secure_machine null))
    .interfaces."system.startup.bootloader".installation.efi_system;
  signed_image =
    runCommand "BOOTX64.EFI" { nativeBuildInputs = [ sbsigntool ]; }
      ''
        sbsign --key ${key_store}/second.key --cert ${key_store}/second.pem \
          --output "$out" ${unsigned_tree}/EFI/BOOT/BOOTX64.EFI
      '';
  machine = secure_machine {
    adapter = "uefi_image";
    adapters.uefi_image = {
      image = "${signed_image}";
      certificates = [
        "${key_store}/first.pem"
        "${key_store}/second.pem"
      ];
      signer = {
        key = "${key_store}/second.key";
        certificate = "${key_store}/second.pem";
      };
    };
  };
  boot_signing = writeShellApplication {
    name = "boot-signing";
    runtimeInputs = [
      coreutils
      e2fsprogs
      findutils
      gnupg
      sbsigntool
      util-linux
    ];
    text = ''
      disk="$1"
      export GNUPGHOME="$PWD/signing"
      mkdir --mode 0700 "$GNUPGHOME"
      gpg --batch --quiet --import ${card_secret_key}
      number=1
      while [ "$(partx --show --noheadings --output TYPE --nr "$number" "$disk")" \
        = c12a7328-f81f-11d2-ba4b-00a0c93ec93b ]; do
        number=$((number + 1))
      done
      start=$(partx --show --noheadings --output START --nr "$number" "$disk")
      sectors=$(partx --show --noheadings --output SECTORS --nr "$number" "$disk")
      dd if="$disk" of=partition.img bs=512 skip="$start" count="$sectors" status=none
      mkdir tree
      debugfs -R "rdump /boot tree" partition.img
      : > commands
      find tree -type f ! -name '*.sig' -print0 |
        while IFS= read -r -d "" file; do
          if [ "$(head --bytes 2 "$file")" = MZ ]; then
            sbsign --key ${key_store}/second.key --cert ${key_store}/second.pem \
              --output "$file.signed" "$file"
            mv "$file.signed" "$file"
            relative="''${file#tree}"
            {
              echo "cd $(dirname "$relative")"
              echo "rm $(basename "$relative")"
              echo "write $file $(basename "$relative")"
            } >> commands
          fi
          gpg --batch --yes --detach-sign --output "$file.sig" "$file"
          relative="''${file#tree}"
          echo "cd $(dirname "$relative")" >> commands
          echo "write $file.sig $(basename "$relative").sig" >> commands
        done
      debugfs -w -f commands partition.img
      dd if=partition.img of="$disk" bs=512 seek="$start" conv=notrunc status=none
      rm --recursive tree partition.img commands "$GNUPGHOME"
    '';
  };
in
machine_run.gate {
  name = "secure_boot";
  inherit machine;
  report_tag = "secure_boot";
  board = "q35";
  boot_source = "secure_uefi";
  firmware_variables = "${key_store}/own.fd";
  disk_preparation = "${boot_signing}/bin/boot-signing";
  success_report = "cymenixos login:";
  subsequent_boots = [
    {
      boot_source = "secure_uefi";
      firmware_variables = "${key_store}/foreign.fd";
      success_report = "Access Denied";
    }
  ];
}
