{ cymenixos, ... }:
let
  inherit (builtins) match;
  cache_program = cymenixos.packages.callPackage ../. { };
  script = cache_program.text;
  theme_pattern = "[^%]*for theme_directory in \"[$]program_tree\"/share/icons/[*]; do[^%]*";
  cache_pattern = "[^%]*gtk-update-icon-cache --ignore-theme-index \"[$]theme_directory\"[^%]*";
  link_pattern = "[^%]*ln --symbolic \"[$]theme_source\"/[*] \"[$]theme_directory/\"[^%]*";
in
[
  {
    name = "the cache program is the program icon-cache";
    outcome = cache_program.meta.mainProgram;
    expectation = "icon-cache";
  }
  {
    name = "the cache program reads the path of the environment as its first argument";
    outcome = match "[^%]*\nprogram_tree=\"[$]1\"\n[^%]*" script != null;
    expectation = true;
  }
  {
    name = "the cache program writes the cache of every theme of icons of the environment";
    outcome = {
      theme = match theme_pattern script != null;
      cache = match cache_pattern script != null;
    };
    expectation = {
      theme = true;
      cache = true;
    };
  }
  {
    name = "a theme of one program without a cache becomes a directory of links first";
    outcome = match link_pattern script != null;
    expectation = true;
  }
]
