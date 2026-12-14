{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    filling
    type
    ;
  inherit (cymenixos.tree.ports.flavors.session) shell;
  variants = errors: map (stated_error: stated_error.variant) errors;
  type_errors =
    structure_type: value:
    variants (
      type.errors {
        type = structure_type;
        inherit value;
      }
    );
  work = filling {
    type = cymenixos.linux.structures.channels.shell;
    value = { };
  };
  offered_work = filling {
    type = cymenixos.linux.structures.channels.shell;
    value.initialization.conclusion.z_shell = "tma";
  };
  language_texts = {
    posix_shell = null;
    bourne_again_shell = null;
    z_shell = null;
    friendly_interactive_shell = null;
  };
  package = {
    type = "derivation";
    outPath = "/zsh";
  };
in
[
  {
    name = "the shell belongs to a user";
    outcome = shell.markers;
    expectation = [ cymenixos.authority.account_marker ];
  }
  {
    name = "replacing the shell costs an activation";
    outcome = shell.adapter_cost;
    expectation = cost.activation;
  }
  {
    name = "a flavor may leave the shell out";
    outcome = shell.adapters.name;
    expectation = "optional";
  }
  {
    name = "a flavor has one shell and no entries";
    outcome = shell.entry;
    expectation = null;
  }
  {
    name = "a setting the shell does not declare is refused";
    outcome = type_errors shell.settings { prompt = 10; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the history of the shell is a structure, never a number";
    outcome = type_errors shell.settings { history = 10; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a history shared by the account without lines that repeat conforms";
    outcome = type_errors shell.settings {
      history = {
        size = 10000;
        scope = "account";
        exclusions = [ "consecutive_duplicate" ];
      };
      line_editor.key_map = "vi";
    };
    expectation = [ ];
  }
  {
    name = "the shell receives no initialization by default";
    outcome = work;
    expectation = {
      initialization = {
        body = language_texts;
        conclusion = language_texts;
      };
    };
  }
  {
    name = "a conclusion alone leaves the body of the initialization empty";
    outcome = offered_work.initialization;
    expectation = {
      body = language_texts;
      conclusion = language_texts // {
        z_shell = "tma";
      };
    };
  }
  {
    name = "an alias of the shell is no artifact of Linux, so its channel refuses one";
    outcome = type_errors cymenixos.linux.structures.channels.shell {
      aliases.tls = "herdr-ls";
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "an alias of the shell is a text in the interface of a role";
    outcome = type_errors cymenixos.applications.structures.interface {
      application.command = "herdr";
      aliases.tls = 7;
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name =
      "the shell reads the aliases of the terminals, the editors, the managers and the remote"
      + " storages of files, the clients of the version control, the package managers and the"
      + " multiplexers";
    outcome = map (role: role.name) (
      cymenixos.applications.roles (removeAttrs shell.dependencies [ "theme" ])
    );
    expectation = [
      "multiplexer"
      "applications.package_manager"
      "applications.terminal"
      "applications.files.manager"
      "applications.files.remote_storage"
      "applications.text.editors"
      "applications.development.version_control.clients"
    ];
  }
  {
    name = "an initialization of the shell is a text under its language";
    outcome = type_errors cymenixos.linux.structures.channels.shell {
      initialization.body.z_shell = [ ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a language of the shell is named by its language, never by the program zsh";
    outcome = type_errors cymenixos.linux.structures.channels.shell {
      initialization.body.zsh = "a";
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "an initialization of the shell names a language the port declares";
    outcome = type_errors cymenixos.linux.structures.channels.shell {
      initialization.body.powershell = "a";
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "a offer states its initialization in every language it has a text for";
    outcome = type_errors cymenixos.linux.structures.channels.shell {
      initialization.body = {
        posix_shell = "a";
        bourne_again_shell = "a";
        z_shell = "a";
        friendly_interactive_shell = "a";
      };
    };
    expectation = [ ];
  }
  {
    name = "the initialization of the shell has a body and a conclusion alone";
    outcome = type_errors cymenixos.linux.structures.channels.shell {
      initialization.opening = { };
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "closing initializations beside the initialization are refused";
    outcome = type_errors cymenixos.linux.structures.channels.shell {
      closing_initializations = { };
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "the interface of the shell states its package alone, which names its program";
    outcome = type_errors shell.interface { inherit package; };
    expectation = [ ];
  }
  {
    name = "the interface of the shell knows no path of a login shell and no language";
    outcome = type_errors shell.interface {
      login_path = "/usr/bin/zsh";
      inherit package;
      language = "z_shell";
    };
    expectation = [
      "field_excess"
      "field_excess"
    ];
  }
]
