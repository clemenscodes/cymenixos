{
  stdenvNoCC,
  writeText,
  grub,
  menu_search_path,
  format,
  platform_modules,
}:
let
  inherit (builtins) concatStringsSep;
  embedded_configuration = writeText "embedded.cfg" ''
    search --no-floppy --set=root --file ${menu_search_path}
    configfile ${menu_search_path}
  '';
  modules = platform_modules ++ [
    "part_gpt"
    "part_msdos"
    "lvm"
    "ext2"
    "btrfs"
    "fat"
    "squash4"
    "iso9660"
    "search"
    "search_fs_file"
    "configfile"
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
  image_options = concatStringsSep " " [
    "--format=${format}"
    "--output=$out"
    "--config=${embedded_configuration}"
    "--prefix=/boot/grub"
  ];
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
