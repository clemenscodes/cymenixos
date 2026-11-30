{ core }:
let
  inherit (builtins) head;
  inherit (core.module_system) cost port;
  ports = {
    system.users = port { adapter_cost = cost.migration; } // {
      key = "system.users";
    };
    flavors =
      port {
        adapter_cost = cost.reboot;
        entry = "flavor";
      }
      // {
        base.hierarchy = port { adapter_cost = cost.activation; };
        session.shell = port { adapter_cost = cost.activation; };
      };
  };
  lib.unique = elements: elements;
  packages = {
    inherit lib;
    bashInteractive = "/bash";
    util-linux = "/util-linux";
  };
  account_database = import ../. {
    inherit core ports packages;
    account_home = name: if name == "root" then "/root" else "/home/${name}";
    home_activation = name: "/generation/homes/${name}/activation";
  };
  zsh = {
    type = "derivation";
    outPath = "/zsh";
    meta.mainProgram = "zsh";
  };
  flavor_dependencies = {
    flavors.entries = {
      desktop = { };
      gaming = { };
    };
    shells = { };
  };
  outcome =
    dependencies: accounts:
    account_database.implementation {
      node = { inherit accounts; };
      inherit dependencies;
    };
  contributions =
    accounts:
    let
      flavor_outcome = outcome flavor_dependencies accounts;
    in
    flavor_outcome.contributions;
  value = accounts: (head (contributions accounts)).value;
  fish_dependencies = flavor_dependencies // {
    shells."desktop.alice".program = "/fish/bin/fish";
  };
  flavor_shells =
    let
      fish_contributions =
        (outcome fish_dependencies { inherit alice; }).contributions;
      alice_shell = contribution: (head contribution.value.accounts).shell;
    in
    map alice_shell fish_contributions;
  alice = {
    password_file = "/persist/secrets/alice";
    shell = zsh;
  };
in
[
  {
    name = "the account database belongs to the users";
    outcome = {
      port = account_database.port.key;
      inherit (account_database) name;
    };
    expectation = {
      port = "system.users";
      name = "account_database";
    };
  }
  {
    name = "the account database addresses the hierarchy of every flavor";
    outcome = map (contribution: contribution.address) (contributions { });
    expectation = [
      { flavor = "desktop"; }
      { flavor = "gaming"; }
    ];
  }
  {
    name = "root is the one account by default, with its password locked";
    outcome = (value { }).accounts;
    expectation = [
      {
        name = "root";
        password_file = null;
        groups = [ ];
        shell = "/bash/bin/bash";
        home = "/root";
        identifier = 0;
      }
    ];
  }
  {
    name = "an account follows root with its home, its shell and no group of its own";
    outcome = (value { inherit alice; }).accounts;
    expectation = [
      {
        name = "alice";
        password_file = "/persist/secrets/alice";
        groups = [ ];
        shell = "/usr/bin/zsh";
        home = "/home/alice";
        identifier = null;
      }
      {
        name = "root";
        password_file = null;
        groups = [ ];
        shell = "/bash/bin/bash";
        home = "/root";
        identifier = 0;
      }
    ];
  }
  {
    name =
      "the program of the shell role of a user is the login shell of "
      + "the account in that flavor, and the shell of the account elsewhere";
    outcome = flavor_shells;
    expectation = [
      "/fish/bin/fish"
      "/usr/bin/zsh"
    ];
  }
  {
    name = "the shell of an account becomes a program of the hierarchy";
    outcome = map (program: program.outPath) (value { inherit alice; }).programs;
    expectation = [ "/zsh" ];
  }
  {
    name =
      "the home of every account follows the activation "
      + "with the rights and the environment of the account";
    outcome = (value { inherit alice; }).steps.transition;
    expectation = [
      {
        name = "home_alice";
        invocation = {
          program = "/util-linux/bin/setpriv";
          arguments = map core.process.argument.text [
            "--reuid"
            "alice"
            "--regid"
            "alice"
            "--init-groups"
            "--reset-env"
            "/generation/homes/alice/activation"
          ];
        };
        predecessors = [ "activation" ];
      }
    ];
  }
  {
    name = "root has no home of preferences";
    outcome = (value { }).steps.transition;
    expectation = [ ];
  }
]
