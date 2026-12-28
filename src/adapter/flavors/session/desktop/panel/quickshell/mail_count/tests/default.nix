_:
let
  inherit (builtins) concatStringsSep match;
  quoted_argument = argument: "'${argument}'";
  stated_lib.escapeShellArgs =
    arguments: concatStringsSep " " (map quoted_argument arguments);
  mail_count =
    mailboxes:
    import ../. {
      coreutils = "/coreutils";
      findutils = "/findutils";
      lib = stated_lib;
      writeShellApplication = application: application;
      sender = "/bin/notify-send";
      inherit mailboxes;
    };
  quiet_mailbox = {
    directory = ".local/share/mail";
    announcement = null;
  };
  announced_mailbox = {
    directory = ".local/share/mail";
    announcement = {
      summary = "New mail";
      body = null;
    };
  };
  presence =
    mailboxes: pattern: match pattern (mail_count mailboxes).text != null;
  quiet_presence = presence [ quiet_mailbox ];
  announced_presence = presence [ announced_mailbox ];
in
[
  {
    name = "the mail count is a program with coreutils and findutils";
    outcome = {
      inherit (mail_count [ ]) name runtimeInputs;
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
    name = "the mail count counts every mailbox it receives and retains no placeholder";
    outcome = {
      mailbox = quiet_presence ".*count_mailbox '.local/share/mail' '' ''.*";
      placeholder = quiet_presence ".*@mailbox_counts@.*";
    };
    expectation = {
      mailbox = true;
      placeholder = false;
    };
  }
  {
    name = "the mail count announces new mail with the summary a mailbox states";
    outcome = announced_presence ".*count_mailbox '.local/share/mail' 'New mail' ''.*";
    expectation = true;
  }
  {
    name = "the mail count announces through the sender of the panel";
    outcome = {
      sender = announced_presence ".*/bin/notify-send \"[$]summary\".*";
      placeholder = announced_presence ".*@sender@.*";
    };
    expectation = {
      sender = true;
      placeholder = false;
    };
  }
  {
    name = "the mail count of no mailbox counts nothing";
    outcome = presence [ ] ".*count_mailbox '.*";
    expectation = false;
  }
]
