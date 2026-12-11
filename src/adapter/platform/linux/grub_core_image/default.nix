{
  stdenvNoCC,
  writeText,
  grub,
  menu_search_path,
  menu_search_hint ? null,
  menu_search_identity ? null,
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
  hint_option =
    if menu_search_hint == null then "" else "--hint=${menu_search_hint} ";
  hint_place =
    if menu_search_hint == null then "every device" else menu_search_hint;
  search_options = {
    uuid = "--fs-uuid";
    label = "--label";
  };
  search_key =
    if menu_search_identity == null then
      "--file ${menu_search_path}"
    else
      "${search_options.${menu_search_identity.kind}} ${menu_search_identity.value}";
  identity_place =
    if menu_search_identity == null then
      ""
    else
      " in the file system of ${menu_search_identity.kind} ${menu_search_identity.value}";
  embedded_configuration = writeText "embedded.cfg" ''
    ${verification_text}echo "grub: menu at ${menu_search_path}${identity_place} on ${hint_place}"
    search --no-floppy --set=root ${hint_option}${search_key}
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
      "search_fs_uuid"
      "search_label"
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
  passthru.configuration = embedded_configuration;
}
