{ cymenixos, platform, ... }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree) nodes;
  inherit (builtins) elemAt;
  papirus = nodes."flavors/appearance/icons".adapters.papirus;
  error_variant = stated_error: stated_error.variant;
  settings_errors =
    value:
    map error_variant (
      type.errors {
        type = papirus.settings;
        inherit value;
      }
    );
  filled_settings =
    value:
    filling {
      type = papirus.settings;
      inherit value;
    };
  themed_outcome =
    theme: exception: value:
    papirus.implementation {
      node.appearance.theme = exception;
      dependencies = { inherit theme; };
      settings = filled_settings value;
    };
  outcome = themed_outcome null { };
  latte_theme = {
    name = "Catppuccin Latte";
    identity = {
      family = "catppuccin";
      variant = "latte";
      accent = "mauve";
    };
    mode = "light_mode";
  };
  foreign_theme = {
    name = "Night";
    identity = {
      family = "night";
      variant = "deep";
      accent = "red";
    };
    mode = "dark_mode";
  };
  latte_outcome = themed_outcome latte_theme { } { };
  declined_outcome = themed_outcome latte_theme { presence = "absence"; } { };
  package_path = icons_outcome: icons_outcome.interface.package.outPath;
  latte_folders.folders = {
    flavor = "latte";
    accent = "mauve";
  };
  contribution =
    value:
    let
      icons_outcome = outcome value;
    in
    elemAt icons_outcome.contributions 0;
  home = value: (contribution value).value;
  default_contribution = contribution { };
  entry_path = entry: entry.path;
  entry_target = entry: entry.target;
  link_paths = value: map entry_path (home value).links;
  link_target = value: entry_target (elemAt (home value).links 0);
  mocha_folders.folders.flavor = "mocha";
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  icons_flavor.appearance.icons.adapter = "papirus";
  icons_instance =
    arguments:
    fixture.instance (
      {
        flavor = icons_flavor;
        scope = "appearance";
        key = "icons";
      }
      // arguments
    );
in
[
  {
    name = "papirus states no name and no folders of its own by default";
    outcome = filled_settings { };
    expectation = {
      inherit (filled_settings { }) package;
      name = null;
      folders = {
        flavor = null;
        accent = null;
      };
    };
  }
  {
    name = "papirus names the dark theme without a theme";
    outcome = (outcome { }).interface.name;
    expectation = "Papirus-Dark";
  }
  {
    name = "the folders of papirus are blue macchiato without a theme";
    outcome = package_path (outcome { });
    expectation = package_path (outcome {
      folders = {
        flavor = "macchiato";
        accent = "blue";
      };
    });
  }
  {
    name = "papirus names the light theme for a theme in the light mode";
    outcome = latte_outcome.interface.name;
    expectation = "Papirus-Light";
  }
  {
    name = "papirus colors its folders by the flavor and the accent of a catppuccin theme";
    outcome = package_path latte_outcome;
    expectation = package_path (outcome latte_folders);
  }
  {
    name = "papirus keeps blue macchiato folders for a theme beyond catppuccin";
    outcome = package_path (themed_outcome foreign_theme { } { });
    expectation = package_path (outcome { });
  }
  {
    name = "a name papirus states wins over the mode of the theme";
    outcome = (themed_outcome latte_theme { } { name = "Papirus"; }).interface.name;
    expectation = "Papirus";
  }
  {
    name = "an exception that declines the theme keeps the dark theme and its folders";
    outcome = {
      inherit (declined_outcome.interface) name;
      package = package_path declined_outcome;
    };
    expectation = {
      name = "Papirus-Dark";
      package = package_path (outcome { });
    };
  }
  {
    name = "an exception of the theme without a theme in the flavor is an error";
    outcome =
      map error_variant
        (themed_outcome null { mode = "light_mode"; } { }).errors;
    expectation = [ "concern_absence" ];
  }
  {
    name = "papirus names only a theme its package contains";
    outcome = settings_errors { name = "Adwaita"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the folders of papirus take only a flavor and an accent of Catppuccin";
    outcome = settings_errors {
      folders = {
        flavor = "night";
        accent = "black";
      };
    };
    expectation = [
      "type_mismatch"
      "type_mismatch"
    ];
  }
  {
    name = "the package of papirus is a derivation, never a text";
    outcome = settings_errors { package = "papirus"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "papirus states the name of its theme";
    outcome = (outcome { name = "Papirus-Light"; }).interface.name;
    expectation = "Papirus-Light";
  }
  {
    name = "papirus offers its package with the folders of its settings";
    outcome = (builtins.parseDrvName (outcome { }).interface.package.name).name;
    expectation = "catppuccin-papirus-folders";
  }
  {
    name = "the interface of papirus conforms to the port of the icons";
    outcome = type.errors {
      type = papirus.port.interface;
      value = (outcome { }).interface;
    };
    expectation = [ ];
  }
  {
    name = "the name of the theme names its links";
    outcome = link_paths { };
    expectation = [
      ".icons/Papirus-Dark"
      ".local/share/icons/Papirus-Dark"
    ];
  }
  {
    name = "the flavor of the folders builds a package of its own";
    outcome = link_target mocha_folders == link_target { };
    expectation = false;
  }
  {
    name = "the contribution of papirus conforms to the home of its user";
    outcome = type.errors {
      type = default_contribution.receiver.reception.structure;
      inherit (default_contribution) value;
    };
    expectation = [ ];
  }
  {
    name = "a machine with papirus as the icons of alice and bob assembles";
    outcome = (icons_instance { }).errors;
    expectation = [ ];
  }
  {
    name = "every user of a flavor with papirus reads its theme";
    outcome = {
      alice = (icons_instance { user = "alice"; }).interface.name;
      bob = (icons_instance { user = "bob"; }).interface.name;
    };
    expectation = {
      alice = "Papirus-Dark";
      bob = "Papirus-Dark";
    };
  }
]
