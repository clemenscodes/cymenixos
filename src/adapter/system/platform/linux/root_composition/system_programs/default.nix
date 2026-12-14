{ cymenixos }:
{
  paths,
  outputs,
  directories,
  caches,
}:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos.packages.lib) concatMapStrings escapeShellArg;
  inherit (cymenixos.packages) buildEnv;
  root_path = directory: "/${directory}";
  linked_directories = map root_path (directories ++ [ "sbin" ]);
  cache_line = program: "${escapeShellArg program} \"$out\"\n";
  cache_lines = concatMapStrings cache_line caches;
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
    ${cache_lines}
  '';
}
