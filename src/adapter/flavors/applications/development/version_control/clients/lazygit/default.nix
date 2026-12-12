{ cymenixos, ... }:
let
  inherit (cymenixos)
    account_home
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (builtins)
    attrNames
    attrValues
    concatStringsSep
    readFile
    replaceStrings
    ;
  inherit (packages) lib writeText;
  inherit (lib)
    escapeShellArg
    genAttrs
    getExe
    mapAttrsToList
    optional
    ;
  inherit (structure) field list_field;
  inherit (ports) preferences;
  inherit (ports.flavors.session) shell;
  configuration_path = ".config/lazygit/config.yml";
  template = readFile ./foreign_code/config.yml;
  theme_template = readFile ./foreign_code/theme.yml;
  lazygit_packages = structure "lazygit packages" {
    client = field type.derivation { default = packages.lazygit; };
    comparison = field type.derivation { default = packages.difftastic; };
  };
  shell_settings = structure "lazygit shell" {
    aliases = list_field type.text;
    bindings = field (type.map type.text) { default = { }; };
  };
  binding_line =
    key: command:
    "bindkey -s ${escapeShellArg key} ${escapeShellArg "${command}\\n"}";
  bindings_text =
    bindings:
    if bindings == { } then
      null
    else
      concatStringsSep "\n" (mapAttrsToList binding_line bindings) + "\n";
  configuration_variable = home: theme_file: {
    name = "LG_CONFIG_FILE";
    value = "${theme_file},${home}/${configuration_path}";
  };
  layout_parts = {
    "%Y" = "2006";
    "%y" = "06";
    "%m" = "01";
    "%d" = "02";
    "%e" = "_2";
    "%b" = "Jan";
    "%B" = "January";
    "%a" = "Mon";
    "%A" = "Monday";
    "%H" = "15";
    "%I" = "03";
    "%l" = "3";
    "%M" = "04";
    "%S" = "05";
    "%p" = "PM";
    "%Z" = "MST";
    "%z" = "-0700";
    "%%" = "%";
  };
  time_layout =
    pattern:
    replaceStrings (attrNames layout_parts) (attrValues layout_parts) pattern;
  clock_layouts = {
    twelve_hour_cycle = "3:04PM";
    twenty_four_hour_cycle = "15:04";
  };
  default_layouts = {
    date = "02 Jan 06";
    time = clock_layouts.twelve_hour_cycle;
  };
  date_layout =
    region:
    if region == null || region.clock.patterns.date == null then
      default_layouts.date
    else
      time_layout region.clock.patterns.date;
  clock_layout =
    region:
    if region == null then
      default_layouts.time
    else if region.clock.patterns.time != null then
      time_layout region.clock.patterns.time
    else if region.clock.hour_cycle != null then
      clock_layouts.${region.clock.hour_cycle}
    else
      default_layouts.time;
  nerd_fonts_version =
    font: if font != null && font.features.icons == "presence" then "3" else "";
  theme_configuration =
    theme:
    writeText "theme.yml" (
      cymenixos.appearance.palette_text theme.palette theme_template
    );
in
adapter {
  port = ports.flavors.applications.development.version_control.clients;
  name = "lazygit";
  receivers = [
    preferences
    shell
  ];
  settings = structure "lazygit" {
    packages = field lazygit_packages { default = { }; };
    shell = field shell_settings { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      entries,
      ...
    }:
    let
      home = account_home entries.user;
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      theme = theme_concern.value;
      region_concern = cymenixos.concern {
        port = ports.flavors.region;
        interface = dependencies.region;
        exception = node.region;
        path = [ "region" ];
      };
      region = region_concern.value;
      monospace_concern = cymenixos.concern {
        port = ports.flavors.appearance.fonts.monospace;
        interface = dependencies.fonts.monospace;
        exception = node.appearance.fonts.monospace;
        path = [
          "appearance"
          "fonts"
          "monospace"
        ];
      };
      monospace_font = monospace_concern.value;
      inherit (settings.packages) client comparison;
      configuration_variables = optional (theme != null) (
        configuration_variable home "${theme_configuration theme}"
      );
      configuration_text =
        replaceStrings
          [
            "@difftastic@"
            "@time_format@"
            "@short_time_format@"
            "@nerd_fonts_version@"
          ]
          [
            "${comparison}"
            (date_layout region)
            (clock_layout region)
            (nerd_fonts_version monospace_font)
          ]
          template;
      configuration = writeText "config.yml" configuration_text;
    in
    {
      errors =
        theme_concern.errors ++ region_concern.errors ++ monospace_concern.errors;
      interface.default = node.default_client == entries.adapter;
      interface.application = {
        command = getExe client;
        desktop_entry = null;
        media_types = [ ];
      };
      contributions = [
        (contribution shell {
          aliases = genAttrs settings.shell.aliases (_: "lazygit");
          initialization.body.zsh = bindings_text settings.shell.bindings;
        })
        (contribution preferences {
          programs = [ client ];
          files = [
            {
              path = configuration_path;
              source = "${configuration}";
            }
          ];
          session.variables = configuration_variables;
        })
      ];
    };
}
