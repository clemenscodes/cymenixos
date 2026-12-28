{ cymenixos, ... }:
let
  inherit (builtins) match;
  inherit (cymenixos.packages) callPackage;
  board = callPackage ../. {
    configuration = "/nix/store/a-board/config";
    options = {
      switches = {
        MAINBOARD_USE_LIBGFXINIT = false;
        VGA_ROM_RUN = true;
      };
      values.CBFS_SIZE = "0xbdf000";
    };
  };
  plain_board = callPackage ../. {
    configuration = "/nix/store/a-board/config";
  };
  option_pattern =
    "'\\^\\(# \\)\\?CONFIG_\\(MAINBOARD_USE_LIBGFXINIT\\|VGA_ROM_RUN\\|CBFS_SIZE\\)"
    + "\\(=\\| is not set\\)'";
  text_presence = pattern: match "[^%]*${pattern}[^%]*" board.buildPhase != null;
in
[
  {
    name =
      "the options replace every line of the configuration that names them, "
      + "set or not set, and follow it instead of it";
    outcome = map text_presence [
      option_pattern
      "\n# CONFIG_MAINBOARD_USE_LIBGFXINIT is not set\nCONFIG_VGA_ROM_RUN=y\n"
      "\nCONFIG_CBFS_SIZE=0xbdf000\nOPTIONS\n"
      "<<'OPTIONS'\n"
    ];
    expectation = [
      true
      true
      true
      true
    ];
  }
  {
    name = "a board without options retains every line of its configuration";
    outcome = match "[^%]*OPTIONS[^%]*" plain_board.buildPhase;
    expectation = null;
  }
]
