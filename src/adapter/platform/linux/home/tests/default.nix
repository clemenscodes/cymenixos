{ core, platform }:
let
  inherit (builtins)
    attrNames
    elemAt
    filter
    head
    match
    ;
  inherit (core.process) program_step;
  inherit (platform) home;
  kitty_file = {
    path = ".config/kitty/kitty.conf";
    source = "/kitty.conf";
    mode = "0644";
  };
  profile_line =
    user:
    let
      profile = "/home/${user}/.local/state/cymenixos/profile";
    in
    {
      search = "export PATH=\"${profile}/bin:\${PATH}\"\n";
      data = "export XDG_DATA_DIRS=\"${profile}/share:/usr/local/share:/usr/share\"\n";
    };
  alice_lines = profile_line "alice";
  bob_lines = profile_line "bob";
  keys_step = program_step "keys" "/sops" [ "--decrypt" ] [ ];
  contribution_record = value: {
    path = [
      "flavors"
      "desktop"
      "applications"
      "terminal"
    ];
    inherit value;
  };
  variable_home =
    variables:
    home {
      user_name = "bob";
      contribution_records = map (variable: {
        inherit (variable) path;
        value.session.variables = [ variable.variable ];
      }) variables;
    };
  editor_variable = path: value: {
    inherit path;
    variable = {
      name = "EDITOR";
      inherit value;
    };
  };
  alice_home = home {
    user_name = "alice";
    contribution_records = map contribution_record [
      {
        files = [ kitty_file ];
        links = [
          {
            path = ".local/bin/terminal";
            target = "/kitty/bin/kitty";
          }
        ];
        directories = [
          {
            path = ".local/share/kitty";
            mode = "0700";
          }
        ];
        session.variables = [
          {
            name = "TERMINAL";
            value = "kitty";
          }
        ];
        activation.steps = [ keys_step ];
      }
      {
        session.variables = [
          {
            name = "TERMINAL";
            value = "kitty";
          }
        ];
      }
    ];
  };
  entry_view = entry: {
    inherit (entry) path kind;
    mode = entry.mode or null;
  };
  step_name = step: step.name;
  argument_text = argument: argument.text;
  named_step =
    name:
    let
      name_presence = step: step.name == name;
    in
    head (filter name_presence alice_home.plan.steps);
  unit_directories = "\"[$]out/lib/systemd\" \"[$]out/share/systemd\" \"[$]out/etc/systemd\"";
  unit_pattern = ".*rm --recursive --force ${unit_directories}.*";
in
[
  {
    name = "every entry of a home lives below the home of its user";
    outcome = map entry_view alice_home.entries;
    expectation = [
      {
        path = "/home/alice/.local/share/kitty";
        kind = "directory";
        mode = "0700";
      }
      {
        path = "/home/alice/.local/bin/terminal";
        kind = "link";
        mode = null;
      }
      {
        path = "/home/alice/.local/state/cymenixos/profile";
        kind = "link";
        mode = null;
      }
      {
        path = "/home/alice/.config/kitty/kitty.conf";
        kind = "file";
        mode = "0644";
      }
    ];
  }
  {
    name =
      "the plan of a home places its entries, and then follows the steps of"
      + " its roles";
    outcome = map step_name alice_home.plan.steps;
    expectation = [
      "placement"
      "keys"
    ];
  }
  {
    name = "a step of the activation of a role follows the placement";
    outcome = (named_step "keys").predecessors;
    expectation = [ "placement" ];
  }
  {
    name =
      "the placement hands the record of the home and its state directory"
      + " to cymenixos place";
    outcome =
      let
        inherit (named_step "placement") invocation predecessors;
        arguments = map argument_text invocation.arguments;
        program_pattern = "/nix/store/.*/bin/cymenixos";
        record_pattern = "/nix/store/.*-home-alice-record";
        record_path = elemAt arguments 1;
      in
      {
        program = match program_pattern invocation.program != null;
        request = elemAt arguments 0;
        record = match record_pattern record_path != null;
        state_directory = elemAt arguments 2;
        inherit predecessors;
      };
    expectation = {
      program = true;
      request = "place";
      record = true;
      state_directory = "/home/alice/.local/state/cymenixos";
      predecessors = [ ];
    };
  }
  {
    name = "the generation of a home contains the variables of the sessions of its user";
    outcome = attrNames alice_home.generation.entries;
    expectation = [
      "activation"
      "configuration.json"
      "environment"
      "profile"
    ];
  }
  {
    name = "the profile leaves out every unit of systemd the programs bring";
    outcome = match unit_pattern alice_home.profile.postBuild != null;
    expectation = true;
  }
  {
    name = "a variable that two roles state with the same value is one line";
    outcome = alice_home.session_environment;
    expectation =
      alice_lines.search + "export TERMINAL=\"kitty\"\n" + alice_lines.data;
  }
  {
    name = "two different values of a single valued variable are a collision";
    outcome =
      map core.error.description
        (variable_home [
          (editor_variable [ "neovim" ] "nvim")
          (editor_variable [ "zed" ] "zed")
        ]).errors;
    expectation = [
      "session_variables.EDITOR: different values from neovim and zed"
    ];
  }
  {
    name = "a list valued variable joins its values with its separator";
    outcome =
      (variable_home [
        {
          path = [ "mesa" ];
          variable = {
            name = "LD_LIBRARY_PATH";
            value = "/usr/lib/dri";
            separator = ":";
          };
        }
        {
          path = [ "sane" ];
          variable = {
            name = "LD_LIBRARY_PATH";
            value = "/usr/lib/sane";
            separator = ":";
          };
        }
      ]).session_environment;
    expectation =
      "export LD_LIBRARY_PATH=\"/usr/lib/dri:/usr/lib/sane\"\n"
      + bob_lines.search
      + bob_lines.data;
  }
  {
    name = "a quote in a value is escaped in the written line";
    outcome =
      (variable_home [ (editor_variable [ "neovim" ] "print \"hi\"") ])
      .session_environment;
    expectation =
      "export EDITOR=\"print \\\"hi\\\"\"\n" + bob_lines.search + bob_lines.data;
  }
  {
    name = "a home links the services the account services define for its user";
    outcome =
      (home {
        user_name = "bob";
        contribution_records = [ ];
        service_directory = "/account-services-bob";
      }).generation.entries.services;
    expectation = "/account-services-bob";
  }
]
