{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    structure
    type
    ;
  inherit (builtins)
    attrNames
    attrValues
    baseNameOf
    concatMap
    concatStringsSep
    filter
    ;
  inherit (cymenixos.linux.paths) runtime_directory;
  inherit (packages)
    lib
    openssh
    writeText
    ;
  inherit (lib)
    concatLists
    filterAttrs
    mapAttrsToList
    mapAttrs
    nameValuePair
    optional
    ;
  seconds = duration: toString (duration.milliseconds / 1000);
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
  restriction = host: if host.identity.exclusivity then "yes" else null;
  switch_value =
    activation:
    if activation == null then
      null
    else if activation then
      "yes"
    else
      "no";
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
      inherit (sockets) local_path forwarding_directory;
      socket_file = baseNameOf local_path;
    in
    {
      host_socket = "${account_runtime_directory}/${forwarding_directory}/%L/${socket_file}";
      local_socket = "${account_runtime_directory}/${local_path}";
    };
  key_names = [
    "agent"
    "card"
  ];
  key_dependencies = {
    agent = "agents";
    card = "cards";
  };
  socket_presence = interface: interface.sockets != null;
  interface_sockets = interface: interface.sockets;
  role_sockets =
    keys: name:
    let
      interfaces = attrValues keys.${key_dependencies.${name}};
    in
    map interface_sockets (filter socket_presence interfaces);
  key_forwardings =
    keys: connection:
    let
      stated_keys = connection.forwardings.keys;
      key_presence = name: stated_keys.${name} != null && stated_keys.${name};
      present_names = filter key_presence key_names;
      name_forwardings = name: map key_forwarding (role_sockets keys name);
    in
    concatMap name_forwardings present_names;
  forwarding_errors =
    keys: path: connection:
    let
      stated_keys = connection.forwardings.keys;
      key_absence =
        name:
        stated_keys.${name} != null
        && stated_keys.${name}
        && role_sockets keys name == [ ];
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
      forwardings =
        key_forwardings keys connection ++ connection.forwardings.remote_sockets;
      forwarding_options = map remote_forwarding_option forwardings;
    in
    {
      leading = [
        (nameValuePair "ForwardAgent" (switch_value connection.forwardings.agent))
      ];
      trailing = [
        (nameValuePair "IdentitiesOnly" (restriction connection))
        (nameValuePair "IdentityFile" connection.identity.path)
        (nameValuePair "Port" (optional_text connection.port))
        (nameValuePair "ProxyJump" connection.jump)
        (nameValuePair "ServerAliveInterval" (
          optional_seconds connection.keepalive_interval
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
  key_secret =
    publications: user: path: name: connection:
    cymenixos.secrets.reading {
      inherit publications name;
      path = path ++ [
        "identity"
        "key"
      ];
      source = connection.identity.key;
      owner = user;
    };
  key_presence = connection: connection.identity.key != null;
  published_connection =
    publications: user: path: name: connection:
    let
      key_path =
        if key_presence connection then
          (key_secret publications user path name connection).path
        else
          null;
    in
    connection
    // {
      identity = connection.identity // {
        path = key_path;
      };
    };
  host_identity_name = host: "openssh/hosts/${host}/identity";
  defaults_identity_name = "openssh/identity";
in
adapter {
  port = ports.flavors.applications.remote.shell;
  name = "openssh";
  realizations = [ "home" ];
  dependencies.secrets = type.required_map (
    type.adapter ports.flavors.security.secrets
  );
  kernel_interfaces = [ "linux" ];
  settings = structure "openssh" {
    package = structure.field type.derivation { default = openssh; };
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
      inherit (settings) package;
      inherit (dependencies) keys;
      inherit (entries) user;
      publications = dependencies.secrets;
      host_path = host: [
        "hosts"
        host
      ];
      hosts = mapAttrs (
        host:
        published_connection publications user (host_path host) (
          host_identity_name host
        )
      ) node.hosts;
      defaults = published_connection publications user [
        "defaults"
      ] defaults_identity_name node.defaults;
      host_readings = mapAttrsToList (
        host: key_secret publications user (host_path host) (host_identity_name host)
      ) (filterAttrs (_: key_presence) node.hosts);
      defaults_readings = optional (key_presence node.defaults) (
        key_secret publications user [ "defaults" ] defaults_identity_name node.defaults
      );
      key_readings = host_readings ++ defaults_readings;
      key_offers = map (reading: reading.offer) key_readings;
      blocks =
        concatLists (mapAttrsToList (host_blocks keys) hosts)
        ++ defaults_blocks keys defaults;
      errors =
        concatLists (mapAttrsToList (host_forwarding_errors keys) node.hosts)
        ++ forwarding_errors keys [ "defaults" ] node.defaults
        ++ concatMap (reading: reading.errors) key_readings;
      configuration_text = concatStringsSep "\n\n" blocks + "\n";
      configuration = writeText "ssh-config" configuration_text;
    in
    {
      inherit errors;
      interface.aliases = attrNames node.hosts;
      interface.realization = {
        home = [
          {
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
            persistence.directories = [ ".ssh" ];
            secrets = key_offers;
          }
        ];
      };
    };
}
