{ cymenixos, ... }:
let
  inherit (builtins) match;
  system_programs = import ../. { inherit cymenixos; };
  environment = system_programs {
    paths = [ cymenixos.packages.hello ];
    outputs = [ "man" ];
    directories = [
      "bin"
      "share"
    ];
    caches = [ "/nix/store/cache-program/bin/cache" ];
  };
  script = environment.postBuild;
  cache_pattern = "[^%]*/nix/store/cache-program/bin/cache \"[$]out\"[^%]*";
  font_pattern = "[^%]*fc-cache --sysroot \"\\$font_root\"[^%]*";
  font_cache_pattern = "[^%]*mkdir --parents \"\\$font_root/usr/lib/fontconfig/cache\"[^%]*";
  link_pattern =
    "[^%]*ln --symbolic \"\\$\\(readlink \"\\$program\"\\)\" "
    + "\"\\$out/bin/\\$program_name\"[^%]*";
  unit_directories = "\"[$]out/lib/systemd\" \"[$]out/share/systemd\" \"[$]out/etc/systemd\"";
  unit_pattern = ".*rm --recursive --force ${unit_directories}.*";
in
[
  {
    name = "the environment leaves out every unit of systemd the programs bring";
    outcome = match unit_pattern script != null;
    expectation = true;
  }
  {
    name = "the environment runs every program of the caches with its own path";
    outcome = match cache_pattern script != null;
    expectation = true;
  }
  {
    name = "the environment of the programs is named system-programs";
    outcome = environment.name;
    expectation = "system-programs";
  }
  {
    name = "the environment links the directories and sbin from the root";
    outcome = environment.pathsToLink;
    expectation = [
      "/bin"
      "/share"
      "/sbin"
    ];
  }
  {
    name = "the environment installs the extra outputs it receives";
    outcome = environment.extraOutputsToInstall;
    expectation = [ "man" ];
  }
  {
    name = "a collision of two programs is an error of the build";
    outcome = environment.ignoreCollisions;
    expectation = false;
  }
  {
    name = "the environment creates every directory it receives";
    outcome = match "[^%]*for directory in bin share; do[^%]*" script != null;
    expectation = true;
  }
  {
    name = "a program of sbin keeps its name in bin";
    outcome = match link_pattern script != null;
    expectation = true;
  }
  {
    name = "the environment merges sbin into bin";
    outcome = match "[^%]*rm --recursive \"\\$out/sbin\"[^%]*" script != null;
    expectation = true;
  }
  {
    name = "the environment caches its fonts for /usr/share/fonts";
    outcome = {
      program = match font_pattern script != null;
      cache = match font_cache_pattern script != null;
    };
    expectation = {
      program = true;
      cache = true;
    };
  }
]
