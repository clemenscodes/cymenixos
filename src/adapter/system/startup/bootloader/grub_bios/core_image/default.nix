{
  grub2,
  stdenvNoCC,
  writeText,
  menu_search_path,
  format,
}:
let
  inherit (builtins) concatStringsSep;
  embedded_configuration = writeText "embedded.cfg" ''
    search --no-floppy --set=root --file ${menu_search_path}
    configfile ${menu_search_path}
  '';
  modules = [
    "biosdisk"
    "part_gpt"
    "ext2"
    "btrfs"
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
  name = "grub-bios-core-${format}.img";
  dontUnpack = true;
  nativeBuildInputs = [ grub2 ];
  buildPhase = ''
    grub-mkimage ${image_options} ${concatStringsSep " " modules}
  '';
  dontInstall = true;
}
