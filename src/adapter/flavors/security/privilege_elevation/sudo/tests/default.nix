{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    filter
    head
    match
    ;
  sudo =
    cymenixos.tree.nodes."flavors/security/privilege_elevation".adapters.sudo;
  yielded = sudo.implementation {
    node = { };
    settings = { };
    contributions = [ ];
  };
  receiver_key = contribution: contribution.receiver.key;
  receiving = key: contribution: receiver_key contribution == key;
  value_for = key: (head (filter (receiving key) yielded.contributions)).value;
  hierarchy = value_for "flavors.(flavor).base.hierarchy";
  authorization = value_for "flavors.(flavor).security.authorization";
  stack = value_for "flavors.(flavor).security.authentication.stack";
  store_name = text: head (match "/nix/store/[a-z0-9]{32}-(.*)" text);
  entry_path = entry: entry.path;
in
[
  {
    name = "sudo takes no rule beside the grants";
    outcome = sudo.settings.fields;
    expectation = { };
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
