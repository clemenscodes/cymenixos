{
  coreutils,
  gnutar,
  lib,
  stdenvNoCC,
  writeShellApplication,
  writeText,
  grub,
  menu_search_path,
  menu_search_hint ? null,
  menu_search_identity ? null,
  format,
  platform_modules,
  public_keys ? [ ],
  firmware_verification ? false,
  start_list ? false,
}:
let
  inherit (builtins) concatStringsSep readFile;
  inherit (lib) escapeShellArgs;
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
  hint_location =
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
  identity_location =
    if menu_search_identity == null then
      ""
    else
      " in the file system of ${menu_search_identity.kind} ${menu_search_identity.value}";
  restart_seconds = 30;
  menu_path = if start_list then "(memdisk)/menu.cfg" else menu_search_path;
  start_name = "start.cfg";
  start_configuration = writeText start_name ''
    ${verification_text}regexp --set=1:loader_device '^\(([^)]*)\)' "$cmdpath"
    export loader_device
    echo "grub: menu at ${menu_search_path}${identity_location} on ${hint_location}"
    if search --no-floppy --set=root ${hint_option}${search_key}; then
      configfile ${menu_path}
    fi
    echo "grub: no menu started"
    echo "grub: restart in ${toString restart_seconds} seconds, Escape opens the shell"
    if sleep --interruptible ${toString restart_seconds}; then
      reboot
    fi
  '';
  memdisk_verification_text =
    if verification_presence then
      ''
        set check_signatures=no
      ''
    else
      "";
  embedded_configuration = writeText "embedded.cfg" ''
    ${memdisk_verification_text}normal (memdisk)/${start_name}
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
  list_modules =
    if start_list then
      [
        "gcry_sha256"
        "start_list"
      ]
    else
      [ ];
  modules =
    platform_modules
    ++ verification_modules
    ++ list_modules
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
      "memdisk"
      "tar"
      "regexp"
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
      "sleep"
      "reboot"
      "all_video"
      "gfxterm"
      "gfxterm_background"
      "gfxmenu"
      "font"
      "png"
      "jpeg"
    ];
  image_options = [
    "--format=${format}"
    "--config=${embedded_configuration}"
    "--prefix=/boot/grub"
  ]
  ++ key_options
  ++ shim_options;
  listed_image = writeShellApplication {
    name = "grub-listed-image";
    runtimeInputs = [
      coreutils
      gnutar
      grub
    ];
    runtimeEnv.START_CONFIGURATION = "${start_configuration}";
    text = ''
      image_options=(${escapeShellArgs (image_options ++ modules)})
    ''
    + readFile ./listed_image.sh;
  };
in
stdenvNoCC.mkDerivation {
  name = "grub-core-${format}.img";
  dontUnpack = true;
  nativeBuildInputs = [ grub ];
  buildPhase = ''
    mkdir memdisk
    cp ${start_configuration} memdisk/${start_name}
    tar --create --format=ustar --file=memdisk.tar --directory=memdisk ${start_name}
    grub-mkimage --output=$out --memdisk=memdisk.tar \
      ${concatStringsSep " " (image_options ++ modules)}
  '';
  dontInstall = true;
  passthru = {
    configuration = start_configuration;
    embedded = embedded_configuration;
    inherit listed_image;
  };
}
