{ cymenixos, ... }:
let
  inherit (builtins) attrNames concatStringsSep dirOf;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    structure
    type
    ;
  inherit (cymenixos.packages)
    coreutils
    gnugrep
    gnused
    iproute2
    kmod
    lib
    mullvad
    writeShellApplication
    ;
  inherit (lib) optional;
  inherit (structure) field list_field;
  inherit (process) program_step;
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
  device_directory = "/etc/mullvad-vpn";
  cache_directory = "/var/cache/mullvad-vpn";
  socket_path = "/var/run/mullvad-vpn";
  state_directories = [
    device_directory
    cache_directory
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
  daemon_program = "${mullvad}/bin/mullvad-daemon";
  device_marker = "/run/mullvad-vpn-device-placed";
  device_placement_text =
    device_file:
    if device_file == null then
      ""
    else
      ''
        if [ -r "${device_file}" ] && ! grep -qs logged_in ${device_directory}/device.json; then
          install -D --mode 0600 "${device_file}" ${device_directory}/device.json
          touch ${device_marker}
          echo "mullvad: the declared device was placed"
        fi
      '';
  daemon_start =
    device_file:
    writeShellApplication {
      name = "mullvad-daemon-start";
      runtimeInputs = [
        iproute2
        coreutils
        gnugrep
      ];
      text = ''
        until [ -n "$(ip route show default)" ] || [ -n "$(ip -6 route show default)" ]; do
          sleep 0.5
        done
      ''
      + device_placement_text device_file
      + ''
        exec ${daemon_program} -v --disable-stdout-timestamps
      '';
    };
  daemon_invocation =
    device_file:
    process.invocation "${daemon_start device_file}/bin/mullvad-daemon-start" [ ];
  configuration_retry.seconds = 5;
in
adapter {
  port = ports.flavors.network.virtual_private_network;
  name = "mullvad";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.base.hierarchy
    ports.system.storage.persistence
  ];
  settings = structure "mullvad" {
    blocked_content = list_field content_kind;
    lockdown = field type.boolean { default = false; };
    tunnel_ipv6 = field type.boolean { default = true; };
    device_file = field (type.option type.text) { default = null; };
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
      local_network_line = local_network_lines.${node.local_network};
      lockdown_state = if settings.lockdown then "on" else "off";
      tunnel_ipv6_state = if settings.tunnel_ipv6 then "on" else "off";
      early_firewall_step = program_step "mullvad_early_firewall" daemon_program [
        "--initialize-early-boot-firewall"
      ] activation_predecessors;
      start_steps = optional settings.lockdown early_firewall_step;
      blocking_options = concatStringsSep " " (
        map blocking_option settings.blocked_content
      );
      resolution_directories = optional (name_resolution != null) (
        dirOf name_resolution.record_program
      );
      daemon_path = concatStringsSep ":" (
        [ "${iproute2}/bin" ] ++ resolution_directories
      );
      configuration_script = writeShellApplication {
        name = "mullvad-configuration";
        runtimeInputs = [
          mullvad
          coreutils
          gnused
        ];
        text = ''
          account="$(cat "${node.account_file}")"
          current_account="$(mullvad account get | ${account_filter})"
          if [ "$current_account" != "$account" ]; then
            printf '%s\n' "$account" | mullvad account login
          fi
          if [ -e ${device_marker} ]; then
            mullvad tunnel set rotate-key
            rm ${device_marker}
          fi
          mullvad auto-connect set on
          mullvad lockdown-mode set ${lockdown_state}
          mullvad tunnel set ipv6 ${tunnel_ipv6_state}
          ${local_network_line}
          mullvad dns set default ${blocking_options}
          mullvad disconnect
          sleep 0.1
          mullvad connect
        '';
      };
      configuration_program = "${configuration_script}/bin/mullvad-configuration";
      setup_program = "${setup_script}/bin/mullvad-setup";
      setup_script = writeShellApplication {
        name = "mullvad-setup";
        runtimeInputs = [
          mullvad
          coreutils
        ];
        text = ''
          until [ -S ${socket_path} ]; do
            sleep 0.1
          done
          while ! "${configuration_program}"; do
            sleep ${toString configuration_retry.seconds}
          done
          exec sleep infinity
        '';
      };
    in
    {
      contributions = [
        (contribution ports.flavors.startup.init {
          services = [
            {
              name = "mullvad_daemon";
              log.name = "mullvad_daemon";
              invocation = daemon_invocation settings.device_file // {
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
          programs = [ mullvad ];
          privileged_programs = [
            {
              path = "/usr/bin/mullvad-exclude";
              source = "${mullvad}/bin/mullvad-exclude";
            }
          ];
          steps.transition = transition_steps;
          steps.start = start_steps;
        })
        (contribution ports.system.storage.persistence {
          directories = [
            {
              path = device_directory;
              mode = "0700";
            }
            {
              path = cache_directory;
              mode = "0755";
            }
          ];
        })
      ];
    };
}
