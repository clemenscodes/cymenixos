{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) screen weechat weechatScripts;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (core.process) invocation;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.chat) clients;
  default_scripts = [
    weechatScripts.weechat-notify-send
    weechatScripts.weechat-grep
    weechatScripts.weechat-go
    weechatScripts.weechat-autosort
    weechatScripts.url_hint
    weechatScripts.multiline
    weechatScripts.highmon
    weechatScripts.edit
  ];
  session_name = "weechat-screen";
in
adapter {
  port = clients;
  name = "weechat";
  receivers = [ preferences ];
  settings = structure "weechat" {
    scripts = field (type.list type.derivation) { default = default_scripts; };
  };
  implementation =
    { settings, ... }:
    let
      script_configuration = _: { inherit (settings) scripts; };
      package = weechat.override { configure = script_configuration; };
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
      interface = {
        command = "weechat";
        desktop_entry = "weechat.desktop";
        media_types = [
          "x-scheme-handler/irc"
          "x-scheme-handler/ircs"
        ];
      };
      contributions = [
        (contribution preferences {
          programs = [
            package
            screen
          ];
          session.services.login = [ session_service ];
          persistence.directories = [
            ".config/weechat"
            ".local/share/weechat"
          ];
        })
      ];
    };
}
