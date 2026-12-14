{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    process
    structure
    type
    ;
  inherit (packages)
    coreutils
    lib
    openssh
    writeShellApplication
    ;
  inherit (lib) getExe optionals;
  inherit (structure) field option_field;
  inherit (cymenixos.process.structures) duration;
  socket_name = "ssh-agent";
  seconds = stated_duration: toString (stated_duration.milliseconds / 1000);
  lifetime_arguments =
    lifetime:
    optionals (lifetime != null) [
      "-t"
      (seconds lifetime)
    ];
  agent_program =
    package:
    writeShellApplication {
      name = "ssh-agent-service";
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
  socket_variable = {
    name = "SSH_AUTH_SOCK";
    value = "\${XDG_RUNTIME_DIR}/${socket_name}";
  };
in
adapter {
  port = ports.flavors.applications.keys.agent;
  name = "openssh";
  realizations = [ "home" ];
  kernel_interfaces = [ "linux" ];
  settings = structure "openssh" {
    package = field type.derivation { default = openssh; };
    key_lifetime = option_field duration;
  };
  implementation =
    {
      node,
      settings,
      entries,
      ...
    }:
    let
      inherit (settings) package key_lifetime;
      agent_invocation = process.invocation (getExe (agent_program package)) (
        lifetime_arguments key_lifetime
      );
      agent_service = {
        name = "ssh_agent";
        invocation = agent_invocation;
      };
    in
    {
      interface = {
        programs = null;
        sockets = null;
        default_selection = node.default_agent == entries.adapter;
      };
      interface.realization = {
        home = [
          {
            programs = [ package ];
            session = {
              variables = [ socket_variable ];
              services.login = [ agent_service ];
            };
          }
        ];
      };
    };
}
