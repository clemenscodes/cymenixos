{ packages }:
{
  package,
  command,
  arguments,
}:
let
  inherit (builtins) concatStringsSep;
  inherit (packages) lib makeWrapper symlinkJoin;
  inherit (lib) escapeShellArg;
  argument_text = concatStringsSep " " arguments;
  wrapper = symlinkJoin {
    inherit (package) name;
    paths = [ package ];
    nativeBuildInputs = [ makeWrapper ];
    postBuild = ''
      wrapProgram "$out/bin/${command}" --add-flags ${escapeShellArg argument_text}
    '';
  };
in
if arguments == [ ] then package else wrapper
