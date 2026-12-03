{ platform, packages }:
let
  default_variables = platform.applications.default_variables {
    inherit packages;
  };
  editor_variables =
    default_editor: editor:
    default_variables {
      placeholder = "editor";
      variable_name = "EDITOR";
      collection = { inherit default_editor; };
      entries = {
        flavor = "desktop";
        user = "alice";
        inherit editor;
      };
      command = "nvim";
    };
  browser_variables = default_variables {
    placeholder = "browser";
    variable_name = "BROWSER";
    collection.default_browser = "daily_browser";
    entries.browser = "daily_browser";
    command = "firefox";
  };
in
[
  {
    name = "the default editor names its command in EDITOR";
    outcome = editor_variables "neovim" "neovim";
    expectation = [
      {
        name = "EDITOR";
        value = "nvim";
      }
    ];
  }
  {
    name = "an editor the collection does not name default states no variable";
    outcome = editor_variables "zed" "neovim";
    expectation = [ ];
  }
  {
    name = "a collection without a default editor states no variable";
    outcome = editor_variables null "neovim";
    expectation = [ ];
  }
  {
    name = "the default browser names its command in BROWSER";
    outcome = browser_variables;
    expectation = [
      {
        name = "BROWSER";
        value = "firefox";
      }
    ];
  }
  {
    name = "the variable is the one the caller names";
    outcome = default_variables {
      placeholder = "editor";
      variable_name = "VISUAL";
      collection.default_editor = "neovim";
      entries.editor = "neovim";
      command = "nvim";
    };
    expectation = [
      {
        name = "VISUAL";
        value = "nvim";
      }
    ];
  }
]
