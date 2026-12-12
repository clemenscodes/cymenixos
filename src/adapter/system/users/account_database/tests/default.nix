{ cymenixos, ... }:
let
  inherit (builtins) head;
  inherit (cymenixos) cardinality cost port;
  ports = {
    system.users =
      port {
        adapters = cardinality.optional;
        adapter_cost = cost.migration;
      }
      // {
        key = "system.users";
      };
    flavors =
      port {
        adapters = cardinality.multiple "flavor";
        adapter_cost = cost.reboot;
      }
      // {
        base.hierarchy = port {
          adapters = cardinality.optional;
          adapter_cost = cost.activation;
        };
        base.userland = port {
          adapters = cardinality.optional;
          adapter_cost = cost.activation;
        };
        session.shell = port {
          adapters = cardinality.optional;
          adapter_cost = cost.activation;
        };
      };
  };
  lib.unique = elements: elements;
  packages = {
    inherit lib;
    util-linux = "/util-linux";
  };
  account_database = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages = packages // {
        cymenixos = "/cymenixos";
      };
      account_home = name: if name == "root" then "/root" else "/home/${name}";
      machine_home = name: "/generation/homes/${name}";
    };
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
    userlands = {
      desktop.shell.login.default_path = "/bin/bash";
      gaming.shell.login.default_path = "/bin/bash";
    };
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
    shells."desktop.alice" = {
      login_path = "/usr/bin/fish";
      package = {
        type = "derivation";
        outPath = "/fish";
      };
    };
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
    identifier = null;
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
        shell = "/bin/bash";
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
        shell = "/bin/bash";
        home = "/root";
        identifier = 0;
      }
    ];
  }
  {
    name =
      "the login shell of the shell role of a user, a path of the hierarchy, "
      + "is the shell of the account in that flavor, and its own elsewhere";
    outcome = flavor_shells;
    expectation = [
      "/usr/bin/fish"
      "/usr/bin/zsh"
    ];
  }
  {
    name = "an account keeps the identifier its machine declares, and root keeps 0";
    outcome =
      map (record: record.identifier)
        (value {
          alice = alice // {
            identifier = 1000;
          };
          root = alice;
        }).accounts;
    expectation = [
      1000
      0
    ];
  }
  {
    name = "the shell of an account becomes a program of the hierarchy";
    outcome = map (program: program.outPath) (value { inherit alice; }).programs;
    expectation = [ "/zsh" ];
  }
  {
    name =
      "the home of every account is activated after the machine "
      + "with the rights and the environment of the account";
    outcome = (value { inherit alice; }).steps.transition;
    expectation = [
      {
        name = "home_alice";
        invocation = {
          program = "/util-linux/bin/setpriv";
          arguments = map cymenixos.process.argument.text [
            "--reuid"
            "alice"
            "--regid"
            "alice"
            "--init-groups"
            "--reset-env"
            "/cymenixos/bin/cymenixos"
            "home"
            "activate"
            "/generation/homes/alice"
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
  {
    name = "an account without a shell takes the login shell of each userland";
    outcome =
      map (contribution: (head contribution.value.accounts).shell)
        (outcome (
          flavor_dependencies
          // {
            userlands = {
              desktop.shell.login.default_path = "/bin/bash";
              gaming.shell.login.default_path = "/bin/sh";
            };
          }
        ) { }).contributions;
    expectation = [
      "/bin/bash"
      "/bin/sh"
    ];
  }
  {
    name = "the package of the shell role of a user becomes a program of the hierarchy";
    outcome =
      let
        fish_value =
          (head (outcome fish_dependencies { inherit alice; }).contributions).value;
      in
      map (program: program.outPath) fish_value.programs;
    expectation = [
      "/zsh"
      "/fish"
    ];
  }
]
