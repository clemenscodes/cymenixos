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
    writeText
    ;
  inherit (lib) concatMapStrings optionals unique;
  inherit (process) program_step;
  directory = "${boot_directory}/early_files";
  component_presence = component: isString component && component != "";
  early_directories = early_file: storage.ancestor_directories early_file.path;
  archive_line = line: "${line}\n";
  archive = "${directory}/initramfs.cpio";
  draft = "${archive}.cymenixos-draft";
  path_components = path: filter component_presence (split "/" path);
  archive_directories = unique (concatMap early_directories early_files);
  directory_line = path: ".${path} type=dir uid=0 gid=0 mode=0755";
  file_line =
    early_file:
    let
      path = concatStringsSep "/" (path_components early_file.path);
      attributes = "type=file uid=0 gid=0 mode=0400";
    in
    "./${path} ${attributes} contents=${early_file.source}";
  archive_lines = [
    "#mtree"
  ]
  ++ map directory_line archive_directories
  ++ map file_line early_files;
  specification = writeText "initramfs-early-files.mtree" (
    concatMapStrings archive_line archive_lines
  );
  bsdtar_arguments = [
    "--create"
    "--format=newc"
    "--file=${draft}"
    "@${specification}"
  ];
in
{
  menu_archive = menu_location archive;
  steps = optionals (early_files != [ ]) [
    (program_step "early_directory" "${coreutils}/bin/install"
      [
        "--directory"
        "--mode=0700"
        directory
      ]
      [ "activation" ]
    )
    (program_step "early_archive" "${libarchive}/bin/bsdtar" bsdtar_arguments [
      "early_directory"
    ])
    (program_step "early_archive_placement" "${coreutils}/bin/mv"
      [
        "--force"
        draft
        archive
      ]
      [ "early_archive" ]
    )
  ];
}
