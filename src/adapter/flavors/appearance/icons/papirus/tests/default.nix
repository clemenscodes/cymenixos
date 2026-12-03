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
  outcome =
    value:
    papirus.implementation {
      node = { };
      settings = filled_settings value;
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
    name = "papirus names the dark theme by default";
    outcome = (filled_settings { }).name;
    expectation = "Papirus-Dark";
  }
  {
    name = "the folders of papirus are blue macchiato by default";
    outcome = (filled_settings { }).folders;
    expectation = {
      flavor = "macchiato";
      accent = "blue";
    };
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
    outcome = (outcome { name = "Papirus-Light"; }).interface;
    expectation.name = "Papirus-Light";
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
      alice = (icons_instance { user = "alice"; }).interface;
      bob = (icons_instance { user = "bob"; }).interface;
    };
    expectation = {
      alice.name = "Papirus-Dark";
      bob.name = "Papirus-Dark";
    };
  }
]
