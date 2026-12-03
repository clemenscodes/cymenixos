{ cymenixos, ... }:
let
  inherit (builtins)
    filter
    head
    length
    match
    readFile
    ;
  inherit (cymenixos)
    filling
    ;
  fonts = cymenixos.tree.nodes."flavors/display/fonts";
  inherit (fonts.adapters) fontconfig;
  node = filling {
    type = fonts.port.settings;
    value = {
      families = {
        monospace = "Iosevka";
        sans_serif = "Iosevka";
        serif = "Iosevka";
      };
      replacement = {
        family = "Iosevka";
        families = [ "Arial" ];
      };
    };
  };
  outcome = fontconfig.implementation { inherit node; };
  contribution_receivers = map (
    contribution: contribution.receiver.key
  ) outcome.contributions;
  hierarchy = (head outcome.contributions).value;
  package_name = package: package.name;
  configuration_file = head hierarchy.configuration_files;
  program_names = map package_name hierarchy.programs;
  matching_names = pattern: filter (name: match pattern name != null);
  source_pattern = "/nix/store/[a-z0-9]+-fontconfig-configuration";
  entry_text = readFile "${configuration_file.source}/fonts.conf";
  entry_presence = pattern: match ".*${pattern}.*" entry_text != null;
in
[
  {
    name = "fonts.conf reads /usr/share/fonts with the cache the hierarchy built";
    outcome = {
      hierarchy = entry_presence "<dir>/usr/share/fonts</dir>";
      cache = entry_presence "<cachedir>/usr/lib/fontconfig/cache</cachedir>";
    };
    expectation = {
      hierarchy = true;
      cache = true;
    };
  }
  {
    name = "fonts.conf names no directory of the store";
    outcome = entry_presence "<dir>/nix/store/[^<]*</dir>";
    expectation = false;
  }
  {
    name = "fontconfig fills the hierarchy of the base and nothing else";
    outcome = contribution_receivers;
    expectation = [ "flavors.(flavor).base.hierarchy" ];
  }
  {
    name = "fontconfig installs the fonts, the library and the X11 fonts";
    outcome = [
      (length (matching_names "fontconfig-.*" program_names))
      (length (matching_names "X11-fonts" program_names))
      (length program_names)
    ];
    expectation = [
      1
      1
      5
    ];
  }
  {
    name = "fontconfig links its configuration directory into /etc/fonts";
    outcome = {
      inherit (configuration_file) path;
      source = match source_pattern configuration_file.source != null;
    };
    expectation = {
      path = "/etc/fonts";
      source = true;
    };
  }
  {
    name = "the packages of the fonts are no setting of fontconfig";
    outcome = fontconfig.settings.fields;
    expectation = { };
  }
]
