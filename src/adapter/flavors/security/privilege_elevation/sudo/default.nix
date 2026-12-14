{ cymenixos, ... }:
let
  inherit (builtins) attrNames concatMap concatStringsSep;
  inherit (cymenixos.packages) lib sudo writeText;
  inherit (lib) optional;
  inherit (cymenixos)
    adapter
    ports
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.process.structures) duration;
  inherit (cymenixos.permission.resources) machine_authority;
  groups = structure "sudo groups" {
    confirmation = field type.text { default = "wheel"; };
    conjunction = field type.text { default = "sudo_conjunction"; };
    passage = field type.text { default = "sudo_passage"; };
  };
  lecture_values = {
    first_elevation = "once";
    every_elevation = "always";
  };
  lecture = type.enumeration (attrNames lecture_values);
  timestamp_scopes = {
    terminal = "tty";
    parent_process = "ppid";
    account = "global";
    kernel = "kernel";
  };
  prompt = structure "sudo prompt" {
    timeout = field (type.option duration) { default = null; };
  };
  timestamp = structure "sudo timestamp" {
    scope = field (type.option (type.enumeration (attrNames timestamp_scopes))) {
      default = null;
    };
  };
  logging = structure "sudo logging" {
    file = field (type.option type.text) { default = null; };
  };
  setting_lines =
    settings:
    let
      inherit (settings.prompt) timeout;
      inherit (settings.timestamp) scope;
      inherit (settings.logging) file;
      directories = settings.search_directories;
      directory_path = concatStringsSep ":" directories;
      timeout_line = "Defaults passwd_timeout = ${minutes timeout}";
      scope_line = "Defaults timestamp_type = ${timestamp_scopes.${scope}}";
      file_line = "Defaults logfile = \"${file}\"";
      directory_line = "Defaults secure_path = \"${directory_path}\"";
    in
    optional (timeout != null) timeout_line
    ++ optional (scope != null) scope_line
    ++ optional (file != null) file_line
    ++ optional (directories != null) directory_line;
  conjunction_service = "sudo-conjunction";
  elevation_mechanism = cymenixos.permission.mechanism {
    name = "sudo";
    requirements = [ "authentication" ];
  };
  authority_realization = elevation_groups: {
    resource_name = machine_authority.name;
    actions = [ "act" ];
    elevation = {
      mechanism = elevation_mechanism;
      groups = elevation_groups;
    };
  };
  minutes = cymenixos.process.minutes_text;
  confirmation_lines =
    confirmation:
    let
      inherit (confirmation) retention attempts;
      retention_line = "Defaults timestamp_timeout = ${minutes retention}";
      attempt_line = "Defaults passwd_tries = ${toString attempts}";
    in
    optional (retention != null) retention_line
    ++ optional (attempts != null) attempt_line;
  defaults_lines =
    {
      elevation_groups,
      settings,
      node,
    }:
    let
      inherit (elevation_groups) confirmation conjunction passage;
      elevated_principals = "root,%${confirmation},%${conjunction},%${passage}";
      lecture_value =
        if settings.lecture == null then
          "never"
        else
          lecture_values.${settings.lecture};
    in
    [
      "Defaults lecture = ${lecture_value}"
      "Defaults:%${conjunction} pam_service=${conjunction_service}"
      "Defaults:${elevated_principals} env_keep+=TERMINFO_DIRS"
      "Defaults:${elevated_principals} env_keep+=TERMINFO"
    ]
    ++ confirmation_lines node.confirmation
    ++ setting_lines settings;
  elevation_rules = elevation_groups: [
    {
      accounts = [ "root" ];
      groups = [ ];
      commands = [ "ALL" ];
      options = [ "SETENV" ];
    }
    {
      accounts = [ ];
      groups = [ elevation_groups.confirmation ];
      commands = [ "ALL" ];
      options = [ "SETENV" ];
    }
    {
      accounts = [ ];
      groups = [ elevation_groups.conjunction ];
      commands = [ "ALL" ];
      options = [ "SETENV" ];
    }
    {
      accounts = [ ];
      groups = [ elevation_groups.passage ];
      commands = [ "ALL" ];
      options = [
        "NOPASSWD"
        "SETENV"
      ];
    }
  ];
  tags =
    sudo_rule:
    if sudo_rule.options == [ ] then
      ""
    else
      "${concatStringsSep ":" sudo_rule.options}: ";
  command_list =
    sudo_rule:
    let
      tagged_command = command: "${tags sudo_rule}${command}";
    in
    concatStringsSep ", " (map tagged_command sudo_rule.commands);
  rule_lines =
    sudo_rule:
    let
      commands = command_list sudo_rule;
      account_line = account: "${account}     ALL=(ALL:ALL)    ${commands}";
      group_line = group: "%${group}  ALL=(ALL:ALL)    ${commands}";
    in
    map account_line sudo_rule.accounts ++ map group_line sudo_rule.groups;
in
adapter {
  port = ports.flavors.security.privilege_elevation;
  name = "sudo";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "probes"
    "authorization"
    "authentication"
    "root"
    "elevation"
  ];
  required_realizations = [
    "authorization"
    "authentication"
    "root"
  ];
  settings = structure "sudo" {
    groups = field groups { default = { }; };
    lecture = field (type.option lecture) { default = "first_elevation"; };
    prompt = field prompt { default = { }; };
    timestamp = field timestamp { default = { }; };
    logging = field logging { default = { }; };
    search_directories = field (type.option (type.list type.text)) {
      default = null;
    };
  };
  implementation =
    { node, settings, ... }:
    let
      elevation_groups = settings.groups;
      rules = elevation_rules elevation_groups;
      defaults = defaults_lines {
        inherit elevation_groups settings node;
      };
      sudoers = writeText "sudoers" ''
        ${concatStringsSep "\n" (concatMap rule_lines rules)}

        ${concatStringsSep "\n" defaults}
      '';
      passage_probe = cymenixos.linux.probe {
        name = "elevation";
        expectation = "sudo working for every account of ${elevation_groups.passage}";
        text = ''
          group_line=$(grep "^${elevation_groups.passage}:" /etc/group)
          members=$(echo "$group_line" | cut --delimiter : --fields 4 | tr "," " ")
          for member in $members; do
            elevated_account=$(setpriv --reuid="$member" --regid="$member" --init-groups \
              /usr/bin/sudo --non-interactive "$(command -v id)" --user --name)
            if [ "$elevated_account" != root ]; then
              echo "probe: sudo for $member runs as $elevated_account"
              exit 1
            fi
          done
        '';
      };
    in
    {
      interface.realization = {
        probes = [ { probes = [ passage_probe ]; } ];
        elevation = [ { identifier_variable = "SUDO_UID"; } ];
        authorization = [
          {
            realizations = [ (authority_realization elevation_groups) ];
          }
        ];
        authentication = [
          {
            services = [
              {
                name = "sudo";
                purpose = "elevation";
                session = null;
              }
              {
                name = conjunction_service;
                purpose = "elevation";
                session = null;
                factor_combination = "conjunction";
              }
            ];
          }
        ];
        root = [
          {
            groups = [
              elevation_groups.confirmation
              elevation_groups.conjunction
              elevation_groups.passage
            ];
            command.variables = [
              {
                name = "ELEVATION_PROGRAM";
                value = "/usr/bin/sudo";
              }
            ];
            privileged_programs = [
              {
                path = "/usr/bin/sudo";
                source = "${sudo}/bin/sudo";
              }
              {
                path = "/usr/bin/sudoedit";
                source = "${sudo}/bin/sudoedit";
              }
            ];
            configuration_files = [
              {
                path = "/etc/sudoers";
                source = "${sudoers}";
                mode = "0440";
              }
            ];
          }
        ];
      };
    };
}
