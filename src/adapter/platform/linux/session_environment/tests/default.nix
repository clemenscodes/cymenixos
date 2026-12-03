{ platform }:
let
  inherit (platform) session_environment;
  record = path: name: value: {
    inherit path;
    variables = [ { inherit name value; } ];
  };
in
[
  {
    name = "a variable a single contributor states keeps its value";
    outcome =
      (session_environment [ (record [ "kitty" ] "TERMINAL" "kitty") ]).variables;
    expectation.TERMINAL = "kitty";
  }
  {
    name = "two contributors of different values collide and are both named";
    outcome =
      map (stated_error: stated_error.contributors)
        (session_environment [
          (record [ "neovim" ] "EDITOR" "nvim")
          (record [ "zed" ] "EDITOR" "zed")
        ]).errors;
    expectation = [
      [
        [ "neovim" ]
        [ "zed" ]
      ]
    ];
  }
  {
    name = "a backslash, a quote and a backtick are escaped";
    outcome = (session_environment [ ]).escaped_value "a\\b\"c`d";
    expectation = "a\\\\b\\\"c\\`d";
  }
]
