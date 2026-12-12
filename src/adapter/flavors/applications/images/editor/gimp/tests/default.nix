{ cymenixos, platform }:
let
  inherit (cymenixos) filling type;
  inherit (builtins) head unsafeDiscardStringContext;
  inherit (cymenixos.packages) lib writeText;
  inherit (lib) hasInfix;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) instance program_names;
  gimp = cymenixos.tree.nodes."flavors/applications/images/editor".adapters.gimp;
  editor = instance {
    applications.images.editor.adapter = [ "gimp" ];
    key = "images.editor.adapters.gimp";
  };
  inherit (editor) contributions;
  receiver_path = record: record.receiver_path;
  outcome =
    {
      node_value ? { },
      theme ? null,
    }:
    gimp.implementation {
      node = filling {
        type = gimp.port.settings;
        value = node_value;
      };
      settings = filling {
        type = gimp.settings;
        value = { };
      };
      entries.adapter = "gimp";
      dependencies = { inherit theme; };
    };
  program =
    arguments: head (head (outcome arguments).contributions).value.programs;
  system_configuration =
    arguments: text:
    let
      flag = "--system-gimprc=${writeText "gimprc" text}";
      build_text = (program arguments).buildCommand;
    in
    hasInfix (unsafeDiscardStringContext flag) (
      unsafeDiscardStringContext build_text
    );
  dark_theme.mode = "dark_mode";
  gimp_package = cymenixos.packages.gimp;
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
      window_class = null;
    };
  }
  {
    name = "the package of gimp is a derivation, never a text";
    outcome = settings_errors { package = "gimp"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "gimp prefers its dark theme where the theme of the flavor is dark";
    outcome = system_configuration { theme = dark_theme; } ''
      (prefer-dark-theme yes)
    '';
    expectation = true;
  }
  {
    name = "an exception of the mode turns gimp light";
    outcome =
      system_configuration
        {
          theme = dark_theme;
          node_value.appearance.theme.mode = "light_mode";
        }
        ''
          (prefer-dark-theme no)
        '';
    expectation = true;
  }
  {
    name = "gimp keeps its package unwrapped without a theme";
    outcome = program { } == gimp_package;
    expectation = true;
  }
  {
    name = "gimp keeps its package unwrapped where the node declines the theme";
    outcome =
      program {
        theme = dark_theme;
        node_value.appearance.theme.presence = "absence";
      } == gimp_package;
    expectation = true;
  }
]
