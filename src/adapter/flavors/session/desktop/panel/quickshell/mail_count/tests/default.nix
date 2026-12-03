_:
let
  inherit (builtins) match;
  mail_count = import ../. {
    coreutils = "/coreutils";
    findutils = "/findutils";
    writeShellApplication = application: application;
    mailbox_directory = "/home/alice/mail";
  };
  presence = pattern: match pattern mail_count.text != null;
in
[
  {
    name = "the mail count is a program with coreutils and findutils";
    outcome = {
      inherit (mail_count) name runtimeInputs;
    };
    expectation = {
      name = "qs-mail";
      runtimeInputs = [
        "/coreutils"
        "/findutils"
      ];
    };
  }
  {
    name = "the mail count reads the mailbox directory it receives";
    outcome = {
      directory = presence "mailbox_directory=\"/home/alice/mail\".*";
      placeholder = presence ".*@mailbox_directory@.*";
    };
    expectation = {
      directory = true;
      placeholder = false;
    };
  }
]
