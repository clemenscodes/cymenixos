{
  stdenvNoCC,
  writeText,
  grub,
  menu_search_path,
  format,
  platform_modules,
  public_keys ? [ ],
  firmware_verification ? false,
}:
let
  inherit (builtins) concatStringsSep;
  verification_presence = public_keys != [ ];
  verification_text =
    if verification_presence then
      ''
        set check_signatures=enforce
        export check_signatures
      ''
    else
      "";
  embedded_configuration = writeText "embedded.cfg" ''
    ${verification_text}search --no-floppy --set=root --file ${menu_search_path}
    configfile ${menu_search_path}
  '';
  verification_modules =
    if verification_presence then
      [
        "pgp"
        "gcry_dsa"
        "gcry_rsa"
        "gcry_sha256"
        "gcry_sha512"
      ]
    else
      [ ];
  key_options = map (key: "--pubkey=${key}") public_keys;
  shim_options =
    if
      (verification_presence || firmware_verification) && format == "x86_64-efi"
    then
      [ "--disable-shim-lock" ]
    else
      [ ];
  modules =
    platform_modules
    ++ verification_modules
    ++ [
      "part_gpt"
      "part_msdos"
      "lvm"
      "ext2"
      "btrfs"
      "zfs"
      "fat"
      "squash4"
      "iso9660"
      "search"
      "search_fs_file"
      "configfile"
      "loadenv"
      "normal"
      "linux"
      "echo"
      "test"
      "all_video"
      "gfxterm"
      "gfxterm_background"
      "gfxmenu"
      "font"
      "png"
      "jpeg"
    ];
  image_options = concatStringsSep " " (
    [
      "--format=${format}"
      "--output=$out"
      "--config=${embedded_configuration}"
      "--prefix=/boot/grub"
    ]
    ++ key_options
    ++ shim_options
  );
in
stdenvNoCC.mkDerivation {
  name = "grub-core-${format}.img";
  dontUnpack = true;
  nativeBuildInputs = [ grub ];
  buildPhase = ''
    grub-mkimage ${image_options} ${concatStringsSep " " modules}
  '';
  dontInstall = true;
}
