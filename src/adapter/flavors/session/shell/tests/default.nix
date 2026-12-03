{ cymenixos, ... }:
let
  inherit (cymenixos)
    cost
    filling
    presence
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
    type = shell.reception.structure;
    value = { };
  };
  contributed_work = filling {
    type = shell.reception.structure;
    value = {
      aliases.tls = "herdr-ls";
      initialization.conclusion.zsh = "tma";
    };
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
    outcome = shell.presence;
    expectation = presence.option;
  }
  {
    name = "a flavor has one shell and no entries";
    outcome = shell.entry;
    expectation = null;
  }
  {
    name = "a person states no setting at the shell itself";
    outcome = type_errors shell.settings { history = 10; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the shell receives no alias and no initialization by default";
    outcome = work;
    expectation = {
      aliases = { };
      initialization = {
        body.zsh = null;
        conclusion.zsh = null;
      };
    };
  }
  {
    name = "a conclusion alone leaves the body of the initialization empty";
    outcome = contributed_work.initialization;
    expectation = {
      body.zsh = null;
      conclusion.zsh = "tma";
    };
  }
  {
    name = "an alias of the shell is a text";
    outcome = type_errors shell.reception.structure { aliases.tls = 7; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an initialization of the shell is a text under its language";
    outcome = type_errors shell.reception.structure {
      initialization.body.zsh = [ ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an initialization of the shell names a language the port declares";
    outcome = type_errors shell.reception.structure {
      initialization.body.fish = "a";
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "the initialization of the shell has a body and a conclusion alone";
    outcome = type_errors shell.reception.structure {
      initialization.opening = { };
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "closing initializations beside the initialization are refused";
    outcome = type_errors shell.reception.structure {
      closing_initializations = { };
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "the interface of the shell states its login shell and its package";
    outcome = type_errors shell.interface {
      login_path = "/usr/bin/zsh";
      package = {
        type = "derivation";
        outPath = "/zsh";
      };
    };
    expectation = [ ];
  }
  {
    name = "the interface of the shell without its login shell misses a field";
    outcome = type_errors shell.interface {
      package = {
        type = "derivation";
        outPath = "/zsh";
      };
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "the interface of the shell states no language";
    outcome = type_errors shell.interface {
      login_path = "/usr/bin/zsh";
      package = {
        type = "derivation";
        outPath = "/zsh";
      };
      language = "zsh";
    };
    expectation = [ "field_excess" ];
  }
]
