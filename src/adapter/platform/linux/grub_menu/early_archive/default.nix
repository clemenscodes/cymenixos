{
  packages,
  process,
  storage,
}:
{
  early_files,
  boot_directory,
  menu_location,
}:
let
  inherit (builtins)
    concatMap
    concatStringsSep
    filter
    isString
    split
    ;
  inherit (packages)
    coreutils
    lib
    libarchive
    writeShellApplication
    ;
  inherit (lib) concatMapStrings optionals unique;
  inherit (process) program_step;
  archive = "${boot_directory}/early_files/initramfs.cpio";
  component_presence = component: isString component && component != "";
  early_directories = early_file: storage.ancestor_directories early_file.path;
  path_components = path: filter component_presence (split "/" path);
  archive_directories = unique (concatMap early_directories early_files);
  directory_line = path: "echo '.${path} type=dir uid=0 gid=0 mode=0755'\n";
  directory_lines = concatMapStrings directory_line archive_directories;
  file_line =
    early_file:
    let
      path = concatStringsSep "/" (path_components early_file.path);
    in
    "${path} ${early_file.source}\n";
  file_lines = concatMapStrings file_line early_files;
  writer_program = writeShellApplication {
    name = "early-archive-writer";
    runtimeInputs = [
      coreutils
      libarchive
    ];
    text = ''
      root="$1"
      archive="$root${archive}"
      draft="$archive.cymenixos-draft"
      specification="$archive.mtree"
      install --directory --mode=0700 "$(dirname "$archive")"
      {
        echo '#mtree'
        ${directory_lines}while IFS=' ' read -r path source; do
          if [ -e "$root$source" ]; then
            attributes="type=file uid=0 gid=0 mode=0400"
            echo "./$path $attributes contents=$root$source"
          fi
        done <<'FILES'
      ${file_lines}FILES
      } > "$specification"
      bsdtar --create --format=newc --file="$draft" "@$specification"
      rm "$specification"
      mv --force "$draft" "$archive"
    '';
  };
  writer = "${writer_program}/bin/early-archive-writer";
  presence = early_files != [ ];
in
{
  menu_archive = menu_location archive;
  path = archive;
  writer = if presence then writer else null;
  steps = optionals presence [
    (program_step "early_archive" writer [ "" ] [ "activation" ])
  ];
}
