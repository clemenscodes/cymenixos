{
  coreutils,
  findutils,
  lib,
  writeShellApplication,
  mailboxes,
  sender,
}:
let
  inherit (builtins) concatStringsSep readFile replaceStrings;
  inherit (lib) escapeShellArgs;
  template = readFile ./foreign_code/qs-mail.sh;
  mailbox_line =
    mailbox:
    let
      inherit (mailbox) announcement;
      silence = announcement == null;
      summary = if silence then "" else announcement.summary;
      body_absence = silence || announcement.body == null;
      body = if body_absence then "" else announcement.body;
      arguments = [
        mailbox.directory
        summary
        body
      ];
    in
    "count_mailbox ${escapeShellArgs arguments}";
  mailbox_lines = concatStringsSep "\n" (map mailbox_line mailboxes);
in
writeShellApplication {
  name = "qs-mail";
  runtimeInputs = [
    coreutils
    findutils
  ];
  text =
    replaceStrings [ "@sender@" "@mailbox_counts@" ] [ sender mailbox_lines ]
      template;
}
