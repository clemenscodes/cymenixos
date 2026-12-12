{ cymenixos }:
{
  paths,
  outputs,
  directories,
  caches,
}:
let
  inherit (builtins) concatStringsSep readFile replaceStrings;
  inherit (cymenixos.packages.lib) concatMapStrings escapeShellArg;
  inherit (cymenixos.linux.paths) font_cache;
  inherit (cymenixos.packages)
    buildEnv
    desktop-file-utils
    fontconfig
    gtk3
    shared-mime-info
    writeText
    ;
  desktop_database = "${desktop-file-utils}/bin/update-desktop-database";
  icon_cache = "${gtk3.out}/bin/gtk-update-icon-cache";
  root_path = directory: "/${directory}";
  linked_directories = map root_path (directories ++ [ "sbin" ]);
  font_cache_program = "${fontconfig.bin}/bin/fc-cache";
  cache_line = program: "${escapeShellArg program} \"$out\"\n";
  cache_lines = concatMapStrings cache_line caches;
  font_configuration = writeText "fonts.conf" (
    replaceStrings [ "@cache@" ] [ font_cache ] (readFile ./foreign_code/fonts.conf)
  );
in
buildEnv {
  name = "system-programs";
  inherit paths;
  pathsToLink = linked_directories;
  extraOutputsToInstall = outputs;
  ignoreCollisions = false;
  postBuild = ''
    rm --recursive --force "$out/lib/systemd" "$out/share/systemd" "$out/etc/systemd"
    for directory in ${concatStringsSep " " directories}; do
      mkdir --parents "$out/$directory"
    done
    if [ -e "$out/sbin" ]; then
      for program in "$out"/sbin/*; do
        program_name="$(basename "$program")"
        if [ ! -e "$out/bin/$program_name" ]; then
          ln --symbolic "$(readlink "$program")" "$out/bin/$program_name"
        fi
      done
      rm --recursive "$out/sbin"
    fi
    if [ -w "$out/share/mime" ]; then
      if [ -d "$out/share/mime/packages" ]; then
        export XDG_DATA_DIRS="$out/share" PKGSYSTEM_ENABLE_FSYNC=0
        ${shared-mime-info}/bin/update-mime-database "$out/share/mime"
      fi
    fi
    if [ -w "$out/share/applications" ]; then
      ${desktop_database} "$out/share/applications"
    fi
    for theme_directory in "$out"/share/icons/*; do
      if [ -d "$theme_directory" ]; then
        if [ ! -w "$theme_directory" ]; then
          if [ -L "$theme_directory" ]; then
            if [ ! -r "$theme_directory/icon-theme.cache" ]; then
              theme_source="$(readlink --canonicalize "$theme_directory")"
              rm "$theme_directory"
              mkdir --parents "$theme_directory"
              ln --symbolic "$theme_source"/* "$theme_directory/"
            fi
          fi
        fi
        if [ -w "$theme_directory" ]; then
          rm --force "$theme_directory/icon-theme.cache"
          ${icon_cache} --ignore-theme-index "$theme_directory"
        fi
      fi
    done
    if [ -d "$out/share/fonts" ]; then
      find "$out/share/fonts" -type d -exec touch --no-dereference \
        --date=@1 '{}' '+'
      font_root="$TMPDIR/font-root"
      mkdir --parents "$font_root/etc/fonts"
      ln --symbolic "$out" "$font_root/usr"
      mkdir --parents "$font_root${font_cache}"
      cp ${font_configuration} "$font_root/etc/fonts/fonts.conf"
      HOME="$TMPDIR" FONTCONFIG_FILE="$font_root/etc/fonts/fonts.conf" \
        ${font_cache_program} --sysroot "$font_root"
    fi
    ${cache_lines}
  '';
}
