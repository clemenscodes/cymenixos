{
  ckbcomp,
  lib,
  stdenvNoCC,
  layout,
  model ? null,
  variant ? null,
  options ? [ ],
}:
let
  inherit (builtins) concatStringsSep;
  inherit (lib) escapeShellArgs optionals;
  model_arguments = optionals (model != null) [
    "-model"
    model
  ];
  variant_arguments = optionals (variant != null) [
    "-variant"
    variant
  ];
  option_arguments = optionals (options != [ ]) [
    "-option"
    (concatStringsSep "," options)
  ];
  arguments =
    model_arguments
    ++ [
      "-layout"
      layout
    ]
    ++ variant_arguments
    ++ option_arguments;
in
stdenvNoCC.mkDerivation {
  name = "xkb-console-keymap";
  nativeBuildInputs = [ ckbcomp ];
  inherit layout;
  preferLocalBuild = true;
  buildCommand = ''
    ckbcomp ${escapeShellArgs arguments} > "$out"
  '';
}
