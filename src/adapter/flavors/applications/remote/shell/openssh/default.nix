{
  core,
  platform,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) concatStringsSep filter;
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
    ;
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
  socket_name = "ssh-agent";
  agent_service_program = writeShellApplication {
    name = "ssh_agent_service";
    runtimeInputs = [
      openssh
      coreutils
    ];
    text = ''
      socket="$XDG_RUNTIME_DIR/${socket_name}"
      rm --force "$socket"
      exec ssh-agent -D -a "$socket"
    '';
  };
  agent_invocation =
    process.invocation "${agent_service_program}/bin/ssh_agent_service"
      [ ];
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
  host_block =
    name: host:
    block "Host ${name}" [
      (nameValuePair "HostKeyAlias" host.key_alias)
      (nameValuePair "HostName" host.address)
      (nameValuePair "IdentitiesOnly" (restriction host))
      (nameValuePair "IdentityFile" host.identity.file)
      (nameValuePair "User" host.account)
    ];
  host_blocks =
    name: host:
    optional (host.fallback != null) (fallback_block name host)
    ++ [ (host_block name host) ];
  inherit (platform) private_directory;
in
adapter {
  port = ports.flavors.applications.remote.shell;
  name = "openssh";
  receivers = [ ports.preferences ];
  implementation =
    { node, ... }:
    let
      blocks = concatLists (mapAttrsToList host_blocks node.hosts);
      configuration_text = concatStringsSep "\n\n" blocks + "\n";
      configuration = writeText "ssh-config" configuration_text;
    in
    {
      contributions = [
        (contribution ports.preferences {
          programs = [ openssh ];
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
            variables = [
              {
                name = "SSH_AUTH_SOCK";
                value = "\${XDG_RUNTIME_DIR}/${socket_name}";
              }
            ];
            services.login = [
              {
                name = "ssh_agent";
                invocation = agent_invocation;
              }
            ];
          };
          persistence.directories = [ ".ssh" ];
        })
      ];
    };
}
