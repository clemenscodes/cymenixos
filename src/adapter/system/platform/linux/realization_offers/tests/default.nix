{ core }:
let
  inherit (core.module_system) structure type;
  realization_offers = import ../. { inherit core; };
  home = structure "home" {
    programs = structure.list_field type.text;
    files = structure.list_field type.text;
  };
  instance = name: {
    path = [
      "preferences"
      "alice"
      name
    ];
    entry_names.user = "alice";
  };
  outcome = realizations: {
    inherit realizations;
    instances = {
      editor = instance "editor";
      shell = instance "shell";
    };
  };
  offers =
    realizations:
    realization_offers {
      outcome = outcome realizations;
      channel = "home";
      structure = home;
    };
in
[
  {
    name = "a value of the channel reaches its reader with the defaults of the structure";
    outcome =
      (offers {
        editor.home = [ { programs = [ "vim" ]; } ];
        shell = null;
      }).records;
    expectation = [
      {
        inherit (instance "editor") path entry_names;
        value = {
          programs = [ "vim" ];
          files = [ ];
        };
      }
    ];
  }
  {
    name = "a single value of the channel counts as a list of one";
    outcome =
      map (record: record.value.files)
        (offers {
          editor.home.files = [ ".vimrc" ];
          shell.root = { };
        }).records;
    expectation = [ [ ".vimrc" ] ];
  }
  {
    name = "a value that misses the structure is an error at the realization of its instance";
    outcome =
      map (offer_error: offer_error.path)
        (offers {
          editor.home.programs = [ 1 ];
          shell = null;
        }).errors;
    expectation = [
      [
        "preferences"
        "alice"
        "editor"
        "realization"
        "home"
        0
        "programs"
        0
      ]
    ];
  }
]
