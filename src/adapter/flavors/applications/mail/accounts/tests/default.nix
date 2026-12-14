{
  cymenixos,
  fixture,
  module_system,
}:
let
  inherit (module_system) configuration tree;
  inherit (cymenixos) filling type;
  ports = { };
  accounts = import ../. { inherit cymenixos; };
  scope = children: {
    declaration = null;
    inherit children;
  };
  ports_tree = tree (scope {
    flavors = {
      declaration = import ../../../../. {
        cymenixos = cymenixos // {
          inherit ports;
        };
      };
      children.applications = scope {
        mail = scope {
          accounts = {
            declaration = accounts;
            children = { };
          };
        };
      };
    };
  });
  variants = errors: map (stated_error: stated_error.variant) errors;
  configuration_errors =
    mail_accounts:
    (configuration {
      tree = ports_tree;
      value.flavors = {
        default_flavor = "desktop";
        desktop.applications.mail.accounts = mail_accounts;
      };
    }).errors;
  account = {
    address = "alice@example.com";
    display_name = "Alice";
    login = {
      name = "alice";
      password = fixture.secret;
    };
    servers = {
      submission.host = "smtp.example.com";
      retrieval.host = "imap.example.com";
    };
  };
  settings_errors =
    value:
    variants (
      type.errors {
        type = accounts.settings;
        inherit value;
      }
    );
  mechanism_errors =
    mechanism:
    settings_errors (
      account
      // {
        servers = account.servers // {
          retrieval = {
            host = "imap.example.com";
            authentication = { inherit mechanism; };
          };
        };
      }
    );
  filled_account = filling {
    type = accounts.settings;
    value = account;
  };
in
[
  {
    name = "every account of mail is an entry";
    outcome = accounts.entry;
    expectation = "account";
  }
  {
    name = "the accounts of mail are a role of a user";
    outcome = map (marker: marker.name) accounts.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a flavor may leave out the accounts of mail";
    outcome = accounts.adapters.name;
    expectation = "multiple";
  }
  {
    name = "a change of an account of mail costs an activation";
    outcome = accounts.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "an account with its address, name, login and servers conforms";
    outcome = settings_errors account;
    expectation = [ ];
  }
  {
    name = "an account submits on port 465 and retrieves on 993 by default";
    outcome = {
      submission = filled_account.servers.submission.port;
      retrieval = filled_account.servers.retrieval.port;
    };
    expectation = {
      submission = 465;
      retrieval = 993;
    };
  }
  {
    name = "every server of an account encrypts from the start of its connection by default";
    outcome = {
      submission = filled_account.servers.submission.encryption;
      retrieval = filled_account.servers.retrieval.encryption;
    };
    expectation = {
      submission = "implicit_tls";
      retrieval = "implicit_tls";
    };
  }
  {
    name = "a server of mail may encrypt its connection through STARTTLS";
    outcome = settings_errors (
      account
      // {
        servers = account.servers // {
          submission = {
            host = "smtp.example.com";
            port = 587;
            encryption = "starttls";
          };
        };
      }
    );
    expectation = [ ];
  }
  {
    name = "a server of mail never connects without encryption";
    outcome = settings_errors (
      account
      // {
        servers = account.servers // {
          retrieval = {
            host = "imap.example.com";
            encryption = "none";
          };
        };
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "every server of an account leaves the mechanism of its login to the programs";
    outcome = {
      submission = filled_account.servers.submission.authentication.mechanism;
      retrieval = filled_account.servers.retrieval.authentication.mechanism;
    };
    expectation = {
      submission = null;
      retrieval = null;
    };
  }
  {
    name = "a server of an account may name the mechanism LOGIN or PLAIN";
    outcome = map mechanism_errors [
      "login"
      "plain"
    ];
    expectation = [
      [ ]
      [ ]
    ];
  }
  {
    name = "a mechanism of a server other than LOGIN and PLAIN is an error";
    outcome = mechanism_errors "cram_md5";
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an account of mail without the secret of its password misses a field";
    outcome = settings_errors (
      account // { login = removeAttrs account.login [ "password" ]; }
    );
    expectation = [ "field_absence" ];
  }
  {
    name = "the port of a server of mail is an integer, never a text";
    outcome = settings_errors (
      account
      // {
        servers = account.servers // {
          retrieval = {
            host = "imap.example.com";
            port = "imaps";
          };
        };
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the default account names one of the accounts";
    outcome = configuration_errors {
      default_account = "private";
      private = account;
    };
    expectation = [ ];
  }
  {
    name = "a default account that is no account of mail is an error";
    outcome = variants (configuration_errors {
      default_account = "work";
      private = account;
    });
    expectation = [ "entry_absence" ];
  }
  {
    name = "accounts of mail without a default account miss a field";
    outcome = variants (configuration_errors {
      private = account;
    });
    expectation = [ "field_absence" ];
  }
]
