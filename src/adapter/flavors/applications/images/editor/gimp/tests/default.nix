{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling type;
  inherit (builtins) attrNames head unsafeDiscardStringContext;
  inherit (cymenixos.packages) lib writeText;
  inherit (lib) hasInfix;
  inherit (fixture) instance program_names;
  gimp = cymenixos.tree.nodes."flavors/applications/images/editor".adapters.gimp;
  editor = instance {
    applications.images.editor.adapter = [ "gimp" ];
    key = "images.editor.adapters.gimp";
  };
  homes = editor.realization.home;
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
    arguments: head (head (outcome arguments).interface.realization.home).programs;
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
    name = "gimp fills the home of its user and names itself to Linux, and nothing else";
    outcome = attrNames editor.realization;
    expectation = [
      "applications"
      "home"
    ];
  }
  {
    name = "gimp installs its program for its user";
    outcome = program_names homes;
    expectation = [ "gimp" ];
  }
  {
    name = "gimp starts from the entry of its package and opens no image";
    outcome = editor.interface;
    expectation = {
      default_selection = false;
      aliases = { };
      application = {
        command = "gimp";
        media_types = [ ];
      };
    };
  }
  {
    name = "gimp offers Linux its desktop entry";
    outcome = editor.realization.applications;
    expectation = [
      {
        command = "gimp";
        desktop_entry = "gimp.desktop";
        window_class = null;
      }
    ];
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
    name = "gimp retains its package unwrapped without a theme";
    outcome = program { } == gimp_package;
    expectation = true;
  }
  {
    name = "gimp retains its package unwrapped where the node declines the theme";
    outcome =
      program {
        theme = dark_theme;
        node_value.appearance.theme = null;
      } == gimp_package;
    expectation = true;
  }
]
