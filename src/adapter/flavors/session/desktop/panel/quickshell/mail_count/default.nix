{
  coreutils,
  findutils,
  writeShellApplication,
  mailbox_directory,
}:
let
  inherit (builtins) readFile replaceStrings;
  template = readFile ./foreign_code/qs-mail.sh;
in
writeShellApplication {
  name = "qs-mail";
  runtimeInputs = [
    coreutils
    findutils
  ];
  text = replaceStrings [ "@mailbox_directory@" ] [ mailbox_directory ] template;
}
