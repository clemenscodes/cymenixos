{
  cbfstool,
  coreutils,
  cpio,
  findutils,
  gnugrep,
  gnupg,
  util-linux,
  writeShellApplication,
  text,
}:
writeShellApplication {
  name = "flash-writer";
  runtimeInputs = [
    cbfstool
    coreutils
    cpio
    findutils
    gnugrep
    gnupg
    util-linux
  ];
  inherit text;
}
