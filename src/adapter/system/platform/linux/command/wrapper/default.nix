{ packages }:
let
  inherit (builtins) attrNames concatStringsSep;
  inherit (packages)
    callPackage
    gnutar
    lib
    nix
    openssh
    ;
  inherit (lib) escapeShellArg makeBinPath;
  base_programs = [
    gnutar
    nix
    openssh
  ];
in
{
  program,
  programs ? [ ],
  variables ? { },
}:
let
  variable_flag =
    name: "--set ${escapeShellArg name} ${escapeShellArg variables.${name}}";
  variable_flags = concatStringsSep " " (map variable_flag (attrNames variables));
in
callPackage ./wrapper_package {
  inherit program variable_flags;
  search_path = makeBinPath (base_programs ++ programs);
}
