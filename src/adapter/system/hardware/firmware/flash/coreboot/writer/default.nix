{
  cbfstool,
  coreutils,
  cpio,
  findutils,
  gawk,
  gnugrep,
  gnupg,
  ifdtool,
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
    gawk
    gnugrep
    gnupg
    ifdtool
    util-linux
  ];
  inherit text;
}
