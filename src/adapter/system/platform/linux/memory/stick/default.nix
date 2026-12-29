{
  dosfstools,
  grub2_efi,
  gnutar,
  mtools,
  stdenvNoCC,
  util-linux,
  writeText,
}:
let
  stick_directory = "cymenixos-memory";
  menu = writeText "grub.cfg" ''
    set timeout=0
    search --no-floppy --set=root --file /${stick_directory}/kernel
    source /${stick_directory}/boot.cfg
  '';
  payload_menu = writeText "grub.cfg" ''
    source /${stick_directory}/boot.cfg
  '';
in
memory_image:
stdenvNoCC.mkDerivation {
  name = "memory-stick";
  dontUnpack = true;
  nativeBuildInputs = [
    dosfstools
    grub2_efi
    gnutar
    mtools
    util-linux
  ];
  buildPhase = ''
    tar --extract --file ${memory_image}/memory.tar ./kernel ./initrd ./parameters
    printf 'linux /${stick_directory}/kernel %s\ninitrd /${stick_directory}/initrd\nboot\n' \
      "$(cat parameters)" > boot.cfg
    grub-mkstandalone --format=x86_64-efi --output=BOOTX64.EFI \
      --modules="part_gpt fat search search_fs_file linux configfile normal" \
      "boot/grub/grub.cfg=${menu}"
    payload_bytes=$(
      stat --format %s kernel initrd BOOTX64.EFI boot.cfg | awk '{ s += $1 } END { print s }'
    )
    partition_mebibytes=$(( payload_bytes / 1048576 + 64 ))
    truncate --size "$(( partition_mebibytes + 2 ))M" stick.raw
    printf 'label: gpt\nstart=1MiB, size=%sMiB, type=uefi, name=ESP\n' "$partition_mebibytes" |
      sfdisk --quiet stick.raw
    truncate --size "''${partition_mebibytes}M" partition.raw
    mkfs.vfat -F 32 -n CYMENIXOS partition.raw
    mmd -i partition.raw ::/EFI ::/EFI/BOOT ::/grub ::/${stick_directory}
    mcopy -i partition.raw BOOTX64.EFI ::/EFI/BOOT/BOOTX64.EFI
    mcopy -i partition.raw ${payload_menu} ::/grub/grub.cfg
    mcopy -i partition.raw kernel initrd boot.cfg ::/${stick_directory}/
    dd if=partition.raw of=stick.raw bs=1M seek=1 conv=notrunc status=none
  '';
  installPhase = ''
    mkdir "$out"
    mv stick.raw "$out/"
    cp ${memory_image}/generation "$out/generation"
  '';
}
