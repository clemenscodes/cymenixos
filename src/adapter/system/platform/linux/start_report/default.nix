{ packages, omission_file }:
let
  inherit (builtins) readFile;
  inherit (packages)
    coreutils
    gnugrep
    lib
    libnotify
    writeShellApplication
    ;
  program = writeShellApplication {
    name = "start-report";
    runtimeInputs = [
      coreutils
      gnugrep
      libnotify
    ];
    runtimeEnv.OMISSION_FILE = omission_file;
    text = readFile ./start_report.sh;
  };
in
{
  program = lib.getExe program;
}
