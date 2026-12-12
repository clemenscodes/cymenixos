{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    error
    packages
    ports
    process
    structure
    type
    ;
  inherit (builtins)
    attrNames
    baseNameOf
    concatStringsSep
    filter
    ;
  inherit (cymenixos.linux.paths) runtime_directory;
  inherit (packages)
    coreutils
    lib
    openssh
    writeShellApplication
    writeText
    ;
  inherit (lib)
    concatLists
    mapAttrsToList
    nameValuePair
    optional
    optionals
    ;
  socket_name = "ssh-agent";
  agent_service_program =
    package:
    writeShellApplication {
      name = "ssh_agent_service";
      runtimeInputs = [
        package
        coreutils
      ];
      text = ''
        socket="$XDG_RUNTIME_DIR/${socket_name}"
        rm --force "$socket"
        exec ssh-agent -D -a "$socket" "$@"
      '';
    };
  seconds = duration: toString (duration.milliseconds / 1000);
  lifetime_arguments =
    agent:
    optionals (agent.key_lifetime != null) [
      "-t"
      (seconds agent.key_lifetime)
    ];
  agent_invocation =
    package: agent:
    process.invocation "${agent_service_program package}/bin/ssh_agent_service" (
      lifetime_arguments agent
    );
  value_presence = option: option.value != null;
  option_line = option: "  ${option.name} ${option.value}";
  block =
    header: options:
    let
      stated_options = filter value_presence options;
      lines = [ header ] ++ map option_line stated_options;
    in
    concatStringsSep "\n" lines;
  fallback_block =
    name: host:
    let
      condition = "exec \"${host.fallback.condition}\"";
    in
    block "Match originalhost ${name} ${condition}" [
      (nameValuePair "HostName" host.fallback.address)
    ];
  restriction =
    host: if host.identity.offering == "exclusivity" then "yes" else null;
  switch_values = {
    presence = "yes";
    absence = "no";
  };
  switch_value =
    presence: if presence == null then null else switch_values.${presence};
  optional_text = value: if value == null then null else toString value;
  optional_seconds =
    duration: if duration == null then null else seconds duration;
  remote_forwarding_option =
    forwarding:
    nameValuePair "RemoteForward" "${forwarding.host_socket} ${forwarding.local_socket}";
  account_runtime_directory = "${runtime_directory}/%i";
  key_forwarding =
    sockets:
    let
      inherit (sockets) local forwarding_directory;
      socket_file = baseNameOf local;
    in
    {
      host_socket = "${account_runtime_directory}/${forwarding_directory}/%L/${socket_file}";
      local_socket = "${account_runtime_directory}/${local}";
    };
  key_forwardings =
    keys: connection:
    let
      stated_keys = connection.forwardings.keys;
      key_presence = name: stated_keys.${name} == "presence" && keys.${name} != null;
      present_names = filter key_presence key_names;
      key_sockets = name: key_forwarding keys.${name}.sockets;
    in
    map key_sockets present_names;
  key_names = [
    "agent"
    "card"
  ];
  forwarding_errors =
    keys: path: connection:
    let
      stated_keys = connection.forwardings.keys;
      key_absence = name: stated_keys.${name} == "presence" && keys.${name} == null;
      absence_error =
        name:
        error.absence.concern {
          path = path ++ [
            "forwardings"
            "keys"
            name
          ];
          inherit (ports.flavors.applications.keys.${name}) key;
        };
    in
    map absence_error (filter key_absence key_names);
  host_forwarding_errors =
    keys: name:
    forwarding_errors keys [
      "hosts"
      name
    ];
  connection_options =
    keys: connection:
    let
      forwardings = key_forwardings keys connection ++ connection.forwardings.remote;
      forwarding_options = map remote_forwarding_option forwardings;
    in
    {
      leading = [
        (nameValuePair "ForwardAgent" (switch_value connection.forwardings.agent))
      ];
      trailing = [
        (nameValuePair "IdentitiesOnly" (restriction connection))
        (nameValuePair "IdentityFile" connection.identity.file)
        (nameValuePair "Port" (optional_text connection.port))
        (nameValuePair "ProxyJump" connection.jump)
        (nameValuePair "ServerAliveInterval" (
          optional_seconds connection.keep_alive.interval
        ))
        (nameValuePair "User" connection.account)
      ]
      ++ forwarding_options;
    };
  host_block =
    keys: name: host:
    let
      options = connection_options keys host;
    in
    block "Host ${name}" (
      options.leading
      ++ [
        (nameValuePair "HostKeyAlias" host.key_alias)
        (nameValuePair "HostName" host.address)
      ]
      ++ options.trailing
    );
  defaults_blocks =
    keys: defaults:
    let
      options = connection_options keys defaults;
      stated_options = filter value_presence (options.leading ++ options.trailing);
    in
    optional (stated_options != [ ]) (
      block "Host *" (options.leading ++ options.trailing)
    );
  host_blocks =
    keys: name: host:
    optional (host.fallback != null) (fallback_block name host)
    ++ [ (host_block keys name host) ];
  inherit (cymenixos.linux) private_directory;
in
adapter {
  port = ports.flavors.applications.remote.shell;
  name = "openssh";
  receivers = [ ports.preferences ];
  settings = structure "openssh" {
    package = structure.field type.derivation { default = openssh; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (settings) package;
      inherit (dependencies) keys;
      blocks =
        concatLists (mapAttrsToList (host_blocks keys) node.hosts)
        ++ defaults_blocks keys node.defaults;
      agent_presence = node.agent != null;
      errors =
        concatLists (mapAttrsToList (host_forwarding_errors keys) node.hosts)
        ++ forwarding_errors keys [ "defaults" ] node.defaults;
      configuration_text = concatStringsSep "\n\n" blocks + "\n";
      configuration = writeText "ssh-config" configuration_text;
    in
    {
      inherit errors;
      interface.aliases = attrNames node.hosts;
      contributions = [
        (contribution ports.preferences {
          programs = [ package ];
          directories = [
            (private_directory ".ssh")
            (private_directory ".config/ssh")
          ];
          files = [
            {
              path = ".ssh/config";
              source = "${configuration}";
            }
          ];
          session = {
            variables = optional agent_presence {
              name = "SSH_AUTH_SOCK";
              value = "\${XDG_RUNTIME_DIR}/${socket_name}";
            };
            services.login = optional agent_presence {
              name = "ssh_agent";
              invocation = agent_invocation package node.agent;
            };
          };
          persistence.directories = [ ".ssh" ];
        })
      ];
    };
}
