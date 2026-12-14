{ cymenixos, ... }:
let
  inherit (builtins)
    elemAt
    length
    match
    ;
  fonts = cymenixos.tree.nodes."flavors/display/fonts";
  inherit (fonts.adapters) fontconfig;
  font_package = name: {
    type = "derivation";
    outPath = "/fonts/${name}";
  };
  font_directory =
    names:
    let
      outcome = fontconfig.implementation {
        node = cymenixos.filling {
          type = fonts.port.settings;
          value = {
            packages = map font_package names;
            replacement = {
              family = "Iosevka";
              families = [ ];
            };
          };
        };
        dependencies.fonts = {
          text = { };
          monospace = { };
          symbols = { };
          serif = { };
        };
      };
      inherit (elemAt outcome.interface.realization.root 0) programs;
    in
    elemAt programs (length programs - 1);
  loop_pattern = ".*for font_package in \"/fonts/iosevka\" \"/fonts/lilex\".*";
  scale_pattern = ".*share/X11/fonts.*mkfontscale.*mkfontdir.*";
  single_package = font_directory [ "iosevka" ];
  paired_packages = font_directory [
    "iosevka"
    "lilex"
  ];
in
[
  {
    name = "the font directory of X11 is named X11-fonts";
    outcome = single_package.name;
    expectation = "X11-fonts";
  }
  {
    name = "the font directory links the fonts of every package it receives";
    outcome = match loop_pattern paired_packages.buildCommand != null;
    expectation = true;
  }
  {
    name = "the font directory of one package names no second package";
    outcome = match ".*\"/fonts/lilex\".*" single_package.buildCommand;
    expectation = null;
  }
  {
    name = "the font directory ends in the directory of X11 below its output";
    outcome = match scale_pattern single_package.buildCommand != null;
    expectation = true;
  }
]
