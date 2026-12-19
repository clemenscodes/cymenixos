{ core, platform }:
let
  inherit (builtins) match;
  inherit (core) process;
  inherit (platform) home;
  kitty_file = {
    path = ".config/kitty/kitty.conf";
    source = "/kitty.conf";
    mode = "0644";
  };
  session_lines = {
    search = "export PATH=\"\${PATH}\"\n";
    data = "export XDG_DATA_DIRS=\"/usr/local/share:/usr/share\"\n";
  };
  alice_lines = session_lines;
  bob_lines = session_lines;
  keys_invocation = process.invocation "/sops" [ "--decrypt" ];
  offer_record = value: {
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
      offers = map (variable: {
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
    offers = map offer_record [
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
        activation = [ keys_invocation ];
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
        path = "/home/alice/.config/kitty/kitty.conf";
        kind = "file";
        mode = "0644";
      }
      {
        path = "/home/alice/.profile";
        kind = "file";
        mode = "0644";
      }
    ];
  }
  {
    name = "a home whose roles offer nothing has no entry, not even a .profile";
    outcome =
      (home {
        user_name = "carol";
        offers = [ ];
      }).entries;
    expectation = [ ];
  }
  {
    name =
      "the variables of the sessions of a home are its .profile, which every login through"
      + " /bin/sh reads, such as the session that greetd starts";
    outcome =
      let
        profile_entries = builtins.filter (
          entry: entry.path == "/home/alice/.profile"
        ) alice_home.entries;
      in
      builtins.readFile (builtins.head profile_entries).source
      == alice_home.session_environment;
    expectation = true;
  }
  {
    name = "the invocations the roles offer for a home are one program of that home";
    outcome = match ".*-home-alice-activation.*" "${alice_home.activation}" != null;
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
]
