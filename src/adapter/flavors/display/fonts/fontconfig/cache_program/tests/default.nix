{ cymenixos, ... }:
let
  inherit (builtins) match readFile;
  inherit (cymenixos.packages) callPackage;
  cache_program = callPackage ../. { font_cache = "/usr/lib/fontconfig/cache"; };
  configuration = readFile ../foreign_code/fonts.conf;
  script = cache_program.text;
  touch_pattern =
    "[^%]*find \"[$]program_tree/share/fonts\" -type d -exec "
    + "touch --no-dereference[^%]*--date=@1[^%]*";
  root_pattern = "[^%]*ln --symbolic \"[$]program_tree\" \"[$]font_root/usr\"[^%]*";
  sysroot_pattern = "[^%]*fc-cache --sysroot \"[$]font_root\"[^%]*";
in
[
  {
    name = "the cache program is the program font-cache";
    outcome = cache_program.meta.mainProgram;
    expectation = "font-cache";
  }
  {
    name = "the cache program reads the path of the environment as its first argument";
    outcome = match "[^%]*\nprogram_tree=\"[$]1\"\n[^%]*" script != null;
    expectation = true;
  }
  {
    name = "the cache program writes the cache at the path it receives";
    outcome =
      match "[^%]*\nFONT_CACHE=/usr/lib/fontconfig/cache\n[^%]*" script != null;
    expectation = true;
  }
  {
    name = "the configuration of the run names /usr/share/fonts and the cache";
    outcome = {
      directory = match "[^%]*<dir>/usr/share/fonts</dir>[^%]*" configuration != null;
      cache = match "[^%]*<cachedir>@cache@</cachedir>[^%]*" configuration != null;
      file =
        match "[^%]*\nFONT_CONFIGURATION=[^\n]*-fonts[.]conf\n[^%]*" script != null;
    };
    expectation = {
      directory = true;
      cache = true;
      file = true;
    };
  }
  {
    name = "every directory of the fonts takes the time of change of the store first";
    outcome = match touch_pattern script != null;
    expectation = true;
  }
  {
    name = "the cache is built under a root whose usr is the environment";
    outcome = {
      root = match root_pattern script != null;
      sysroot = match sysroot_pattern script != null;
    };
    expectation = {
      root = true;
      sysroot = true;
    };
  }
]
