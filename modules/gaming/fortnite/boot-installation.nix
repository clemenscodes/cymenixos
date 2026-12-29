{
  certificates,
  coreutils,
  diffutils,
  efibootmgr,
  efiMountPoint,
  entryNumber,
  gnugrep,
  gnused,
  lib,
  loader,
  previousEntryNumber,
  signature,
  util-linux,
  writeShellApplication,
}:
writeShellApplication {
  name = "fortnite-boot-installation";
  runtimeInputs = [coreutils diffutils efibootmgr gnugrep gnused util-linux];
  text = ''
    system=$(readlink --canonicalize-existing "$1")
    specialisation=$(readlink --canonicalize-existing "$system/specialisation/fortnite")
    directory="${efiMountPoint}/EFI/fortnite"
    mountpoint --quiet "${efiMountPoint}"
    mkdir --parents "$directory" "${efiMountPoint}/EFI/BOOT"
    install_file() {
      if ! cmp --quiet "$1" "$2"; then
        cp --dereference --no-preserve=mode "$1" "$2.new"
        sync --file-system "$2.new"
        cmp "$1" "$2.new"
        mv "$2.new" "$2"
      fi
    }
    install_file "$specialisation/kernel" "$directory/kernel.efi"
    install_file "$specialisation/initrd" "$directory/initrd.img"
    for certificate in ${certificates}/*.cer; do
      install_file "$certificate" "$directory/$(basename "$certificate")"
    done
    image_directory=$(mktemp --directory)
    trap 'rm --recursive --force "$image_directory"' EXIT
    image="$image_directory/loader.efi"
    ${lib.getExe loader.listed_image} "${efiMountPoint}/grub/grub.cfg" "${efiMountPoint}" "$image"
    if ! cmp --quiet "$image" "$directory/loader.origin"; then
      cp "$image" "$image_directory/signed.efi"
      ${signature} "$image_directory/signed.efi"
      install_file "$image_directory/signed.efi" "$directory/loader.efi"
    fi
    if ! [ -e "$directory/loader.origin" ] && ! [ -e "$directory/previous.efi" ] && [ -e "${efiMountPoint}/EFI/BOOT/BOOTX64.EFI" ]; then
      install_file "${efiMountPoint}/EFI/BOOT/BOOTX64.EFI" "$directory/previous.efi"
    fi
    install_file "$directory/loader.efi" "${efiMountPoint}/EFI/BOOT/BOOTX64.EFI"
    install_file "$image" "$directory/loader.origin"

    partition=$(findmnt --noheadings --output SOURCE --mountpoint "${efiMountPoint}")
    disk="/dev/$(lsblk --noheadings --nodeps --output PKNAME "$partition")"
    number=$(cat "/sys/class/block/$(basename "$partition")/partition")
    parameters="initrd=\\EFI\\fortnite\\initrd.img init=$specialisation/init"
    parameters="$parameters $(cat "$specialisation/kernel-params")"
    entries=$(efibootmgr)
    if grep --quiet '^Boot${entryNumber}' <<< "$entries"; then
      efibootmgr --quiet --delete-bootnum --bootnum ${entryNumber}
    fi
    efibootmgr --quiet --create-only --bootnum ${entryNumber} --disk "$disk" --part "$number" \
      --label Fortnite --loader '\EFI\fortnite\kernel.efi' --unicode "$parameters"
    entries=$(efibootmgr)
    grep --quiet '^Boot${entryNumber}' <<< "$entries"
    if [ -e "$directory/previous.efi" ] && ! grep --quiet '^Boot${previousEntryNumber}' <<< "$entries"; then
      efibootmgr --quiet --create-only --bootnum ${previousEntryNumber} --disk "$disk" --part "$number" \
        --label 'NixOS without Secure Boot' --loader '\EFI\fortnite\previous.efi'
      order=$(sed --quiet 's/^BootOrder: //p' <<< "$entries")
      efibootmgr --quiet --bootorder "''${order:+$order,}${previousEntryNumber}"
    fi
  '';
}
