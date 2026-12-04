{
  callPackage,
  coreutils,
  e2fsprogs,
  findutils,
  gnupg,
  machine_run,
  platform,
  util-linux,
  writeShellApplication,
}:
let
  inherit
    (callPackage ../flash_rescue/flash_machine { inherit machine_run platform; })
    machine
    flash_image
    ;
  boot_signing = writeShellApplication {
    name = "boot-signing";
    runtimeInputs = [
      coreutils
      e2fsprogs
      findutils
      gnupg
      util-linux
    ];
    text = ''
      disk="$1"
      export GNUPGHOME="$PWD/signing"
      mkdir --mode 0700 "$GNUPGHOME"
      gpg --batch --quiet --import ${../flash_rescue/foreign_code/card_secret.asc}
      start=$(partx --show --noheadings --output START --nr 1 "$disk")
      sectors=$(partx --show --noheadings --output SECTORS --nr 1 "$disk")
      dd if="$disk" of=partition.img bs=512 skip="$start" count="$sectors" status=none
      mkdir tree
      debugfs -R "rdump /boot tree" partition.img
      : > commands
      find tree -type f ! -name '*.sig' -print0 |
        while IFS= read -r -d "" file; do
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
  name = "flash_signed_boot";
  inherit machine;
  report_tag = "flash_signed_boot";
  boot_source = "firmware";
  firmware_image = flash_image;
  disk_bus = "ahci";
  disk_preparation = "${boot_signing}/bin/boot-signing";
  success_report = "cymenixos login:";
  error_reports = [ "the menu of the disk has no signature" ];
}
