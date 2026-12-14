{ platform, packages }:
let
  default_variables = platform.applications.default_variables {
    inherit packages;
  };
  editor_variables =
    default:
    default_variables {
      variable_name = "EDITOR";
      inherit default;
      command = "nvim";
    };
in
[
  {
    name = "the default editor names its command in EDITOR";
    outcome = editor_variables true;
    expectation = [
      {
        name = "EDITOR";
        value = "nvim";
      }
    ];
  }
  {
    name = "an editor that is not the default states no variable";
    outcome = editor_variables false;
    expectation = [ ];
  }
  {
    name = "the variable is the one the caller names";
    outcome = default_variables {
      variable_name = "BROWSER";
      default = true;
      command = "firefox";
    };
    expectation = [
      {
        name = "BROWSER";
        value = "firefox";
      }
    ];
  }
]
