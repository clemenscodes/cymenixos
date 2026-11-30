{ packages, ... }:
let
  inherit (builtins) match;
  system_programs = import ../. { inherit packages; };
  environment = system_programs {
    paths = [ packages.hello ];
    outputs = [ "man" ];
    directories = [
      "bin"
      "share"
    ];
  };
  script = environment.postBuild;
  link_pattern =
    "[^%]*ln --symbolic \"\\$\\(readlink \"\\$program\"\\)\" "
    + "\"\\$out/bin/\\$program_name\"[^%]*";
in
[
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
]
