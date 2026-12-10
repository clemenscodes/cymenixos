{ cymenixos, platform }:
let
  inherit (cymenixos) type;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) instance program_names;
  gimp = cymenixos.tree.nodes."flavors/applications/images/editor".adapters.gimp;
  editor = instance {
    applications.images.editor.adapter = [ "gimp" ];
    key = "images.editor.adapters.gimp";
  };
  inherit (editor) contributions;
  receiver_path = record: record.receiver_path;
  settings_errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = gimp.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a flavor with gimp as the editor of images assembles";
    outcome = editor.errors;
    expectation = [ ];
  }
  {
    name = "gimp fills the home of its user and nothing else";
    outcome = map receiver_path editor.records;
    expectation = [ [ "preferences" ] ];
  }
  {
    name = "gimp installs its program for its user";
    outcome = program_names contributions;
    expectation = [ "gimp" ];
  }
  {
    name = "gimp starts from the entry of its package and opens no image";
    outcome = editor.interface;
    expectation.default = false;
    expectation.application = {
      command = "gimp";
      desktop_entry = "gimp.desktop";
      media_types = [ ];
    };
  }
  {
    name = "the package of gimp is a derivation, never a text";
    outcome = settings_errors { package = "gimp"; };
    expectation = [ "type_mismatch" ];
  }
]
