{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) attrNames concatStringsSep dirOf;
  inherit (packages)
    coreutils
    gnused
    iproute2
    kmod
    lib
    mullvad
    writeShellApplication
    ;
  inherit (lib) optional;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (core) process;
  inherit (process) program_step;
  network_access = type.enumeration [
    "isolation"
    "access"
  ];
  account_filter = "sed --quiet '/account:/s/.* //p'";
  content_options = {
    advertisements = "ads";
    trackers = "trackers";
    malware = "malware";
    gambling = "gambling";
    adult_content = "adult-content";
    social_media = "social-media";
  };
  content_kind = type.enumeration (attrNames content_options);
  local_network_lines = {
    access = "mullvad lan set allow";
    isolation = "mullvad lan set block";
  };
  blocking_option = kind: "--block-${content_options.${kind}}";
  state_directories = [
    "/etc/mullvad-vpn"
    "/var/cache/mullvad-vpn"
    "/var/log/mullvad-vpn"
  ];
  directory_arguments = [ "--parents" ] ++ state_directories;
  directory_program = "${coreutils}/bin/mkdir";
  activation_predecessors = [ "activation" ];
  module_program = "${kmod}/bin/modprobe";
  directory_step =
    program_step "mullvad_directories" directory_program directory_arguments
      activation_predecessors;
  module_step = program_step "mullvad_tunnel_module" module_program [
    "tun"
  ] activation_predecessors;
  transition_steps = [
    directory_step
    module_step
  ];
  daemon_arguments = [
    "-vv"
    "--disable-stdout-timestamps"
  ];
  daemon_program = "${mullvad}/bin/mullvad-daemon";
  daemon_invocation = process.invocation daemon_program daemon_arguments;
in
adapter {
  port = ports.flavors.network.virtual_private_network;
  name = "mullvad";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.base.hierarchy
  ];
  settings = structure "mullvad" {
    local_network = field network_access { default = "isolation"; };
    blocked_content = list_field content_kind;
    graphical_package = field (type.option type.derivation) {
      default = null;
    };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (dependencies) name_resolution;
      local_network_line = local_network_lines.${settings.local_network};
      blocking_options = concatStringsSep " " (
        map blocking_option settings.blocked_content
      );
      resolution_directories = optional (name_resolution != null) (
        dirOf name_resolution.record_program
      );
      daemon_path = concatStringsSep ":" (
        [ "${iproute2}/bin" ] ++ resolution_directories
      );
      setup_program = "${setup_script}/bin/mullvad-setup";
      setup_script = writeShellApplication {
        name = "mullvad-setup";
        runtimeInputs = [
          mullvad
          coreutils
          gnused
        ];
        text = ''
          while ! mullvad status > /dev/null; do
            sleep 1
          done
          account="$(cat "${node.account_file}")"
          current_account="$(mullvad account get | ${account_filter})"
          if [ "$current_account" != "$account" ]; then
            mullvad account login "$account"
          fi
          mullvad auto-connect set on
          ${local_network_line}
          mullvad dns set default ${blocking_options}
          mullvad disconnect
          sleep 0.1
          mullvad connect
          exec sleep infinity
        '';
      };
      graphical_packages = optional (
        settings.graphical_package != null
      ) settings.graphical_package;
    in
    {
      contributions = [
        (contribution ports.flavors.startup.init {
          services = [
            {
              name = "mullvad_daemon";
              log.name = "mullvad_daemon";
              invocation = daemon_invocation // {
                environment.PATH = daemon_path;
              };
            }
            {
              name = "mullvad_setup";
              log.name = "mullvad_setup";
              invocation = process.invocation setup_program [ ];
            }
          ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ mullvad ] ++ graphical_packages;
          privileged_programs = [
            {
              path = "/usr/bin/mullvad-exclude";
              source = "${mullvad}/bin/mullvad-exclude";
            }
          ];
          steps.transition = transition_steps;
        })
      ];
    };
}
