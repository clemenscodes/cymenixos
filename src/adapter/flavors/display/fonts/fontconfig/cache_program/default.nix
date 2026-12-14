{
  coreutils,
  findutils,
  fontconfig,
  writeShellApplication,
  writeText,
  font_cache,
}:
let
  inherit (builtins) readFile replaceStrings;
  configuration_text = readFile ./foreign_code/fonts.conf;
  configuration = writeText "fonts.conf" (
    replaceStrings [ "@cache@" ] [ font_cache ] configuration_text
  );
in
writeShellApplication {
  name = "font-cache";
  runtimeInputs = [
    coreutils
    findutils
    fontconfig.bin
  ];
  runtimeEnv = {
    FONT_CACHE = font_cache;
    FONT_CONFIGURATION = "${configuration}";
  };
  text = readFile ./font_cache.sh;
}
