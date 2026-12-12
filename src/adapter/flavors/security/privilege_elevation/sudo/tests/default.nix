{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    elem
    filter
    head
    isString
    match
    split
    ;
  inherit (cymenixos) filling;
  elevation = cymenixos.tree.nodes."flavors/security/privilege_elevation";
  inherit (elevation.adapters) sudo;
  text_sudo = import ../. {
    cymenixos = cymenixos // {
      inherit (cymenixos.tree) ports;
      packages = {
        inherit (cymenixos.packages) lib;
        sudo = "/sudo";
        writeText = _: text: text;
      };
    };
  };
  declared =
    adapter_value:
    { node, settings }:
    adapter_value.implementation {
      node = filling {
        type = elevation.port.settings;
        value = node;
      };
      settings = filling {
        type = sudo.settings;
        value = settings;
      };
      contributions = [ ];
    };
  yielded = declared sudo {
    node = { };
    settings = { };
  };
  receiver_key = contribution: contribution.receiver.key;
  receiving = key: contribution: receiver_key contribution == key;
  value_for = key: (head (filter (receiving key) yielded.contributions)).value;
  hierarchy = value_for "flavors.(flavor).base.hierarchy";
  authorization = value_for "flavors.(flavor).security.authorization";
  stack = value_for "flavors.(flavor).security.authentication.stack";
  store_name = text: head (match "/nix/store/[a-z0-9]{32}-(.*)" text);
  entry_path = entry: entry.path;
  sudoers_text =
    declaration:
    let
      stated = declared text_sudo declaration;
      hierarchy_key = "flavors.(flavor).base.hierarchy";
      hierarchy_value =
        (head (filter (receiving hierarchy_key) stated.contributions)).value;
    in
    (head hierarchy_value.configuration_files).source;
  sudoers_lines =
    declaration: filter isString (split "\n" (sudoers_text declaration));
  line_presence = line: declaration: elem line (sudoers_lines declaration);
in
[
  {
    name = "sudo states no prompt timeout, timestamp scope, log file or search path by default";
    outcome =
      filter
        (
          line:
          match "Defaults (passwd_timeout|timestamp_type|logfile|secure_path).*" line
          != null
        )
        (sudoers_lines {
          node = { };
          settings = { };
        });
    expectation = [ ];
  }
  {
    name = "a declared prompt timeout, timestamp scope, log file and search path reach the sudoers";
    outcome =
      map
        (
          line:
          line_presence line {
            node.search_directories = [
              "/usr/bin"
              "/bin"
            ];
            settings = {
              prompt.timeout.milliseconds = 60000;
              timestamp.scope = "account";
              logging.file = "/var/log/sudo.log";
            };
          }
        )
        [
          "Defaults passwd_timeout = 1"
          "Defaults timestamp_type = global"
          "Defaults logfile = \"/var/log/sudo.log\""
          "Defaults secure_path = \"/usr/bin:/bin\""
        ];
    expectation = [
      true
      true
      true
      true
    ];
  }
  {
    name = "sudo shows its lecture at the first elevation by default, as sudo does";
    outcome = line_presence "Defaults lecture = once" {
      node = { };
      settings = { };
    };
    expectation = true;
  }
  {
    name = "a declared omission of the lecture reaches the sudoers";
    outcome = line_presence "Defaults lecture = never" {
      node = { };
      settings.lecture = "omission";
    };
    expectation = true;
  }
  {
    name = "sudo states no retention and no attempts by default";
    outcome =
      map
        (
          line:
          line_presence line {
            node = { };
            settings = { };
          }
        )
        [
          "Defaults timestamp_timeout = 5"
          "Defaults passwd_tries = 3"
        ];
    expectation = [
      false
      false
    ];
  }
  {
    name = "a declared retention and number of attempts reach the sudoers";
    outcome =
      map
        (
          line:
          line_presence line {
            node.confirmation = {
              retention.milliseconds = 150000;
              attempts = 5;
            };
            settings = { };
          }
        )
        [
          "Defaults timestamp_timeout = 2.5"
          "Defaults passwd_tries = 5"
        ];
    expectation = [
      true
      true
    ];
  }
  {
    name = "declared groups name the rules, the defaults and the groups of the machine";
    outcome =
      map
        (
          line:
          line_presence line {
            node = { };
            settings.groups = {
              confirmation = "administrators";
              conjunction = "administrators_with_keys";
              passage = "operators";
            };
          }
        )
        [
          "%administrators  ALL=(ALL:ALL)    SETENV: ALL"
          "%operators  ALL=(ALL:ALL)    NOPASSWD:SETENV: ALL"
          "Defaults:%administrators_with_keys pam_service=sudo-conjunction"
        ];
    expectation = [
      true
      true
      true
    ];
  }
  {
    name = "sudo contributes to the authorization, the stack and the hierarchy";
    outcome = map receiver_key yielded.contributions;
    expectation = [
      "flavors.(flavor).security.authorization"
      "flavors.(flavor).security.authentication.stack"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "the services of sudo open no login session, and one requires a factor";
    outcome = stack.services;
    expectation = [
      {
        name = "sudo";
        session = null;
      }
      {
        name = "sudo-conjunction";
        session = null;
        factor_combination = "conjunction";
      }
    ];
  }
  {
    name = "sudo places the file sudoers with the mode 0440";
    outcome = map (file: {
      inherit (file) path mode;
      name = store_name file.source;
    }) hierarchy.configuration_files;
    expectation = [
      {
        path = "/etc/sudoers";
        mode = "0440";
        name = "sudoers";
      }
    ];
  }
  {
    name = "sudo realizes the machine authority through the group of each condition";
    outcome = authorization.realizations;
    expectation = [
      {
        resource_name = "machine_authority";
        actions = [ "act" ];
        elevation = {
          mechanism = {
            name = "sudo";
            predicates = [ ];
            requirements = [ "authentication" ];
          };
          groups = {
            confirmation = "wheel";
            conjunction = "sudo_conjunction";
            passage = "sudo_passage";
          };
        };
      }
    ];
  }
  {
    name = "sudo states no interface";
    outcome = yielded.interface or { };
    expectation = { };
  }
  {
    name = "the machine has the three groups of sudo";
    outcome = hierarchy.groups;
    expectation = [
      "wheel"
      "sudo_conjunction"
      "sudo_passage"
    ];
  }
  {
    name = "sudo hands the hierarchy the programs sudo and sudoedit";
    outcome = map entry_path hierarchy.privileged_programs;
    expectation = [
      "/usr/bin/sudo"
      "/usr/bin/sudoedit"
    ];
  }
  {
    name = "the privileged programs of sudo come from the package sudo";
    outcome = map (entry: baseNameOf entry.source) hierarchy.privileged_programs;
    expectation = [
      "sudo"
      "sudoedit"
    ];
  }
]
