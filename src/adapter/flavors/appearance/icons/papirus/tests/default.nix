{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree) nodes;
  inherit (builtins)
    attrNames
    elemAt
    head
    match
    ;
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
  light_theme = {
    name = "Day";
    mode = "light_mode";
    palette.accent = "#8839ef";
  };
  red_theme = {
    name = "Night";
    mode = "dark_mode";
    palette.accent = "#e0504f";
  };
  light_outcome = themed_outcome light_theme { } { };
  declined_outcome = themed_outcome light_theme null { };
  package_path = icons_outcome: icons_outcome.interface.package.outPath;
  violet_folders.folders.color = "violet";
  red_folders.folders.color = "red";
  home = value: head (outcome value).interface.realization.home;
  entry_path = entry: entry.path;
  entry_target = entry: entry.target;
  link_paths = value: map entry_path (home value).links;
  link_target = value: entry_target (elemAt (home value).links 0);
  green_folders.folders.color = "green";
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
      folders.color = null;
    };
  }
  {
    name = "papirus names the dark theme without a theme";
    outcome = (outcome { }).interface.name;
    expectation = "Papirus-Dark";
  }
  {
    name = "the folders of papirus retain the color of its package without a theme";
    outcome = package_path (outcome { });
    expectation = cymenixos.packages.papirus-icon-theme.outPath;
  }
  {
    name = "papirus names the light theme for a theme in the light mode";
    outcome = light_outcome.interface.name;
    expectation = "Papirus-Light";
  }
  {
    name = "papirus colors its folders by the color nearest to the accent of the theme";
    outcome = {
      violet = package_path light_outcome;
      red = package_path (themed_outcome red_theme { } { });
    };
    expectation = {
      violet = package_path (outcome violet_folders);
      red = package_path (outcome red_folders);
    };
  }
  {
    name = "a color of the folders papirus states wins over the accent of the theme";
    outcome = package_path (themed_outcome red_theme { } green_folders);
    expectation = package_path (outcome green_folders);
  }
  {
    name = "a name papirus states wins over the mode of the theme";
    outcome = (themed_outcome light_theme { } { name = "Papirus"; }).interface.name;
    expectation = "Papirus";
  }
  {
    name = "an exception that declines the theme retains the dark theme and its folders";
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
    name = "the folders of papirus take only a color of the folders of Papirus";
    outcome = settings_errors { folders.color = "mauve"; };
    expectation = [ "type_mismatch" ];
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
    expectation = "papirus-icon-theme";
  }
  {
    name = "the interface of papirus conforms to the port of the icons";
    outcome = type.errors {
      type = papirus.port.interface;
      value = removeAttrs (outcome { }).interface [ "realization" ];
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
    name = "the color of the folders builds a package of its own";
    outcome = link_target green_folders == link_target { };
    expectation = false;
  }
  {
    name = "the realization of papirus in the channel home conforms to the home of its user";
    outcome = type.errors {
      type = cymenixos.linux.structures.channels.home;
      value = home { };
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
  {
    name = "papirus offers its program icon-cache as a cache of the programs in the channel root";
    outcome =
      let
        inherit ((outcome { }).interface) realization;
        root_realization = head realization.root;
      in
      {
        channels = attrNames realization;
        caches = map (match ".*/bin/(icon-cache)") root_realization.program_caches;
      };
    expectation = {
      channels = [
        "home"
        "root"
      ];
      caches = [ [ "icon-cache" ] ];
    };
  }
]
