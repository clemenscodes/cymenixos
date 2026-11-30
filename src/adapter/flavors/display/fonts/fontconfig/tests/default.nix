{ core, platform }:
let
  inherit (builtins)
    filter
    head
    length
    match
    ;
  inherit (core.module_system) filling type;
  fontconfig = platform.tree.nodes."flavors/display/fonts".adapters.fontconfig;
  settings = filling {
    type = fontconfig.settings;
    value = { };
  };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = fontconfig.settings;
        inherit value;
      }
    );
  node = {
    families = {
      monospace = "Iosevka";
      sans_serif = "Iosevka";
      serif = "Iosevka";
      emoji = "Noto Color Emoji";
    };
    replacement = {
      family = "Iosevka";
      families = [ "Arial" ];
    };
  };
  outcome = fontconfig.implementation { inherit node settings; };
  contribution_receivers = map (
    contribution: contribution.receiver.key
  ) outcome.contributions;
  hierarchy = (head outcome.contributions).value;
  package_name = package: package.name;
  configuration_file = head hierarchy.configuration_files;
  program_names = map package_name hierarchy.programs;
  matching_names = pattern: filter (name: match pattern name != null);
  source_pattern = "/nix/store/[a-z0-9]+-fontconfig-configuration";
in
[
  {
    name = "fontconfig fills the hierarchy of the base and nothing else";
    outcome = contribution_receivers;
    expectation = [ "flavors.(flavor).base.hierarchy" ];
  }
  {
    name = "fontconfig installs three families of fonts by default";
    outcome = length settings.packages;
    expectation = 3;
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
    name = "a list of derivations conforms as the packages of fontconfig";
    outcome = errors { packages = [ ]; };
    expectation = [ ];
  }
  {
    name = "a package of fontconfig that is no derivation is a mismatch";
    outcome = errors { packages = [ "Iosevka" ]; };
    expectation = [ "type_mismatch" ];
  }
]
