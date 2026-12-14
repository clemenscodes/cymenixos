{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (packages) lib screen weechat;
  inherit (lib) optional optionalString optionals;
  inherit (cymenixos.region) time_pattern;
  time_command =
    time:
    optionalString (time != null) "/set weechat.look.buffer_time_format ${time}";
  inherit (structure) field option_field;
  inherit (cymenixos.process) invocation;
  inherit (ports.flavors.applications.chat) clients;
  session = structure "weechat session" {
    name = option_field type.text;
  };
  command = "weechat";
in
adapter {
  port = clients;
  name = "weechat";
  realizations = [
    "applications"
    "home"
  ];
  kernel_interfaces = [ "linux" ];
  dependencies = {
    region = type.option (type.adapter ports.flavors.region);
  };
  settings = structure "weechat" {
    region = field (type.option cymenixos.region.structures.exception) {
      default = { };
    };
    scripts = field (type.list type.derivation) { default = [ ]; };
    session = field session { default = { }; };
  };
  implementation =
    {
      settings,
      dependencies,
      ...
    }:
    let
      region_concern = cymenixos.concern {
        port = ports.flavors.region;
        interface = dependencies.region;
        exception = settings.region;
        path = [ "region" ];
      };
      region = region_concern.value;
      time = if region == null then null else time_pattern region.clock;
      script_configuration = _: {
        inherit (settings) scripts;
        init = time_command time;
      };
      package = weechat.override { configure = script_configuration; };
      session_name = settings.session.name;
      session_presence = session_name != null;
      screen_arguments = [
        "-D"
        "-m"
        "-S"
        session_name
        "${package}/bin/weechat"
      ];
      session_service = {
        name = "weechat";
        invocation = invocation "${screen}/bin/screen" screen_arguments;
      };
    in
    {
      inherit (region_concern) errors;
      interface.application = {
        inherit command;
        media_types = [
          "x-scheme-handler/irc"
          "x-scheme-handler/ircs"
        ];
      };
      interface.realization = {
        applications = {
          inherit command;
          desktop_entry = "weechat.desktop";
        };
        home = [
          {
            programs = [ package ] ++ optional session_presence screen;
            session.services.login = optionals session_presence [ session_service ];
            persistence.directories = [
              ".config/weechat"
              ".local/share/weechat"
            ];
          }
        ];
      };
    };
}
