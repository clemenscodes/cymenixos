{ cymenixos, fixture }:
let
  inherit (builtins) attrNames attrValues head;
  inherit (cymenixos)
    cardinality
    cost
    filling
    port
    ;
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
  lib = { inherit (cymenixos.packages.lib) unique; };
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
    secrets = {
      "desktop.age" = fixture.secret_placements.age;
      "gaming.age" = fixture.secret_placements.age;
    };
    realizations.userland = userland_offers {
      desktop = "/bin/bash";
      gaming = "/bin/bash";
    };
  };
  userland_offer = flavor: default_path: {
    path = [
      "flavors"
      flavor
      "base"
      "userland"
    ];
    entry_names = { inherit flavor; };
    value.shell.login = { inherit default_path; };
  };
  userland_offers =
    default_paths:
    map (flavor: userland_offer flavor default_paths.${flavor}) (
      attrNames default_paths
    );
  database_settings =
    value:
    filling {
      type = account_database.settings;
      inherit value;
    };
  passwords.accounts.alice.password = fixture.secret;
  outcome =
    dependencies: accounts:
    account_database.implementation {
      node = { inherit accounts; };
      settings = database_settings passwords;
      inherit dependencies;
    };
  alice_outcome =
    stated_settings:
    account_database.implementation {
      node.accounts = { inherit alice; };
      settings = database_settings stated_settings;
      dependencies = flavor_dependencies;
    };
  unclaimed_errors =
    (alice_outcome { accounts.alice.password = fixture.unclaimed_secret; }).errors;
  error_variants =
    stated_settings:
    map (stated_error: stated_error.variant) (alice_outcome stated_settings).errors;
  locked_value = head (
    head (attrValues (alice_outcome { }).interface.realization.root.entries)
  );
  root_entries =
    dependencies: accounts:
    (outcome dependencies accounts).interface.realization.root.entries;
  flavor_values =
    dependencies: accounts:
    map head (attrValues (root_entries dependencies accounts));
  value = accounts: head (flavor_values flavor_dependencies accounts);
  fish_dependencies = flavor_dependencies // {
    shells."desktop.alice" = {
      package = {
        type = "derivation";
        outPath = "/fish";
        meta.mainProgram = "fish";
      };
    };
  };
  flavor_shells =
    let
      fish_values = flavor_values fish_dependencies { inherit alice; };
      alice_shell = root_value: (head root_value.accounts).shell;
    in
    map alice_shell fish_values;
  alice = {
    shell = zsh;
    identifier = null;
  };
in
[
  {
    name =
      "the password of an account is a secret of every flavor at "
      + "accounts/<account>/password";
    outcome = cymenixos.packages.lib.unique (
      map head (
        attrValues
          (outcome flavor_dependencies { inherit alice; })
          .interface.realization.secrets.entries
      )
    );
    expectation = [
      {
        secrets = [
          {
            name = "accounts/alice/password";
            source = "${fixture.secret}";
            owner = null;
          }
        ];
      }
    ];
  }
  {
    name = "the account database belongs to the users";
    outcome = {
      port = account_database.port.key;
      inherit (account_database) name realizations kernel_interfaces;
    };
    expectation = {
      port = "system.users";
      name = "account_database";
      realizations = [
        "probes"
        "root"
        "secrets"
      ];
      kernel_interfaces = [ "linux" ];
    };
  }
  {
    name = "the account database offers the root of every flavor its own entry";
    outcome = attrNames (root_entries flavor_dependencies { });
    expectation = [
      "desktop"
      "gaming"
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
        password_file = "/run/secrets/accounts/alice/password";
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
      "the login shell of the shell role of a user, a path of the root, "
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
    name = "the shell of an account becomes a program of the root";
    outcome = map (program: program.outPath) (value { inherit alice; }).programs;
    expectation = [ "/zsh" ];
  }
  {
    name =
      "the home of every account is activated after the machine "
      + "with the rights and the environment of the account";
    outcome = (value { inherit alice; }).phases.home_activation;
    expectation = [
      {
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
      }
    ];
  }
  {
    name = "root has no home of preferences";
    outcome = (value { }).phases.home_activation;
    expectation = [ ];
  }
  {
    name = "an account without a shell takes the login shell of each userland";
    outcome = map (root_value: (head root_value.accounts).shell) (
      flavor_values (
        flavor_dependencies
        // {
          realizations.userland = userland_offers {
            desktop = "/bin/bash";
            gaming = "/bin/sh";
          };
        }
      ) { }
    );
    expectation = [
      "/bin/bash"
      "/bin/sh"
    ];
  }
  {
    name = "the package of the shell role of a user becomes a program of the root";
    outcome =
      let
        fish_value = head (flavor_values fish_dependencies { inherit alice; });
      in
      map (program: program.outPath) fish_value.programs;
    expectation = [
      "/zsh"
      "/fish"
    ];
  }
  {
    name = "the account database states the password of an account it receives";
    outcome = database_settings { };
    expectation.accounts = { };
  }
  {
    name = "the password of an account the users do not state is an error";
    outcome = error_variants {
      accounts.bob.password = fixture.secret;
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the password of an account without a password stays locked";
    outcome = map (record: record.password_file) locked_value.accounts;
    expectation = [
      null
      null
    ];
  }
  {
    name = "a password that no adapter of the secrets claims is an error at its setting";
    outcome = map (stated_error: stated_error.path) unclaimed_errors;
    expectation = [
      [
        "adapters"
        "account_database"
        "accounts"
        "alice"
        "password"
      ]
    ];
  }
]
