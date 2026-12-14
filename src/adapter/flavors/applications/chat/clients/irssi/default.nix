{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (builtins)
    attrNames
    concatMap
    concatStringsSep
    isString
    mapAttrs
    readFile
    replaceStrings
    substring
    toString
    ;
  inherit (packages) irssi lib writeText;
  inherit (lib)
    escape
    optional
    optionalString
    optionals
    ;
  inherit (structure) field list_field;
  inherit (ports.flavors.applications.chat) clients;
  inherit (cymenixos.region) time_pattern;
  template = readFile ./foreign_code/config;
  placeholders = [
    "@chatnets@"
    "@servers@"
    "@channels@"
    "@interface_settings@"
  ];
  theme_template = readFile ./foreign_code/cymenixos.theme;
  theme_path = ".irssi/cymenixos.theme";
  hexadecimal_color = color: substring 1 6 color;
  palette_color =
    _: value: if isString value then hexadecimal_color value else value;
  state_color = _: hexadecimal_color;
  irssi_palette =
    palette:
    mapAttrs palette_color palette
    // {
      states = mapAttrs state_color palette.states;
    };
  theme_text =
    palette:
    cymenixos.appearance.palette_text (irssi_palette palette) theme_template;
  theme_entry = theme: {
    path = theme_path;
    source = "${writeText "irssi-theme" (theme_text theme.palette)}";
  };
  theme_lines = [
    (assignment "theme" (quotation "cymenixos"))
    (assignment "colors_ansi_24bit" (switch true))
  ];
  interface_lines =
    theme: time:
    optionals (theme != null) theme_lines
    ++ optional (time != null) (assignment "timestamp_format" (quotation time));
  interface_text =
    lines:
    optionalString (lines != [ ]) (
      "  \"fe-common/core\" = {\n" + concatStringsSep "" lines + "  };\n"
    );
  server = structure "irssi server" {
    address = field type.text { };
    port = field type.integer { default = 6697; };
    autoconnection = field type.boolean { default = false; };
  };
  network = structure "irssi network" {
    servers = list_field server;
    channels = list_field type.text;
  };
  quotation = text: "\"${escape [ "\\" "\"" ] text}\"";
  switch = presence: if presence then "\"yes\"" else "\"no\"";
  entry_text = entries: "  {\n${concatStringsSep "" entries}  }";
  list_text =
    entries: optionalString (entries != [ ]) "${concatStringsSep ",\n" entries}\n";
  assignment = key: value: "    ${key} = ${value};\n";
in
adapter {
  port = clients;
  name = "irssi";
  realizations = [ "home" ];
  kernel_interfaces = [ "linux" ];
  dependencies = {
    theme = type.option (type.adapter ports.flavors.appearance.theme);
    region = type.option (type.adapter ports.flavors.region);
  };
  settings = structure "irssi" {
    appearance = field cymenixos.appearance.structures.exception {
      default = { };
    };
    region = field (type.option cymenixos.region.structures.exception) {
      default = { };
    };
    package = field type.derivation { default = irssi; };
    nick = field type.text { };
    networks = field (type.map network) { default = { }; };
  };
  implementation =
    {
      settings,
      dependencies,
      ...
    }:
    let
      inherit (settings) networks;
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = settings.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      region_concern = cymenixos.concern {
        port = ports.flavors.region;
        interface = dependencies.region;
        exception = settings.region;
        path = [ "region" ];
      };
      theme = theme_concern.value;
      region = region_concern.value;
      time = if region == null then null else time_pattern region.clock;
      theme_entries = optional (theme != null) (theme_entry theme);
      network_names = attrNames networks;
      chatnet_text =
        name:
        concatStringsSep "" [
          "  ${name} = {\n"
          (assignment "type" (quotation "IRC"))
          (assignment "nick" (quotation settings.nick))
          (assignment "autosendcmd" (quotation ""))
          "  };\n"
        ];
      server_text =
        name: stated_server:
        entry_text [
          (assignment "chatnet" (quotation name))
          (assignment "address" (quotation stated_server.address))
          (assignment "port" (quotation (toString stated_server.port)))
          (assignment "use_tls" (switch true))
          (assignment "tls_verify" (switch true))
          (assignment "autoconnect" (switch stated_server.autoconnection))
        ];
      channel_text =
        name: channel:
        entry_text [
          (assignment "name" (quotation channel))
          (assignment "chatnet" (quotation name))
          (assignment "autojoin" (switch true))
        ];
      network_servers = name: map (server_text name) networks.${name}.servers;
      network_channels = name: map (channel_text name) networks.${name}.channels;
      configuration_text = replaceStrings placeholders [
        (concatStringsSep "" (map chatnet_text network_names))
        (list_text (concatMap network_servers network_names))
        (list_text (concatMap network_channels network_names))
        (interface_text (interface_lines theme time))
      ] template;
      configuration = writeText "irssi-config" configuration_text;
    in
    {
      errors = theme_concern.errors ++ region_concern.errors;
      interface.application = {
        command = "irssi";
        media_types = [ ];
      };
      interface.realization = {
        home = [
          {
            programs = [ settings.package ];
            files = [
              {
                path = ".irssi/config";
                source = "${configuration}";
              }
            ]
            ++ theme_entries;
          }
        ];
      };
    };
}
