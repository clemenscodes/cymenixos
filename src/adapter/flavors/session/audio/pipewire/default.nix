{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep readFile replaceStrings;
  inherit (packages)
    lib
    libnotify
    pavucontrol
    pipewire
    pulseaudio
    wireplumber
    writeShellApplication
    writeText
    ;
  inherit (lib) concatMapStrings escapeShellArgs optional;
  output_device = output: output.device;
  output_title = output: output.title;
  output_switch =
    outputs:
    writeShellApplication {
      name = "audio-output-switch";
      runtimeInputs = [
        libnotify
        wireplumber
      ];
      text = ''
        sinks=$(wpctl status | sed -n '/Sinks:/,/Sources:/p')
        first_number() {
          local line
          while IFS= read -r line; do
            if [[ "$line" =~ ([0-9]+)\. ]]; then
              printf '%s\n' "''${BASH_REMATCH[1]}"
              return 0
            fi
          done
          return 0
        }
        sink_number() {
          grep --fixed-strings -- "$1" <<< "$sinks" | first_number || true
        }
        current_number=$(grep --fixed-strings '*' <<< "$sinks" | first_number || true)
        devices=(${escapeShellArgs (map output_device outputs)})
        titles=(${escapeShellArgs (map output_title outputs)})
        count=''${#devices[@]}
        next_index=0
        for index in "''${!devices[@]}"; do
          if [ "$(sink_number "''${devices[$index]}")" = "$current_number" ]; then
            next_index=$(((index + 1) % count))
          fi
        done
        for offset in $(seq 0 $((count - 1))); do
          index=$(((next_index + offset) % count))
          number=$(sink_number "''${devices[$index]}")
          if [ -n "$number" ]; then
            wpctl set-default "$number"
            notify-send "Audio" "''${titles[$index]}" --icon=audio-card
            exit 0
          fi
        done
        echo "audio-output-switch: none of the outputs is present" >&2
        exit 1
      '';
    };
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.services) service;
  login_services = [
    (service "pipewire" "${pipewire}/bin/pipewire")
    (service "wireplumber" "${wireplumber}/bin/wireplumber")
    (service "pipewire_pulse" "${pipewire}/bin/pipewire-pulse")
  ];
  alsa_directory = "${pipewire}/share/alsa/alsa.conf.d";
  foreign_text = name: readFile (./foreign_code + "/${name}");
  alsa_inclusion =
    name:
    replaceStrings [ "@definition@" ] [ "${alsa_directory}/${name}" ] (
      foreign_text "inclusion.conf"
    );
  alsa_definitions = [
    "50-pipewire.conf"
    "99-pipewire-default.conf"
  ];
  compatibility = structure "session pipewire compatibility" {
    package = field (type.option type.derivation) { default = null; };
  };
  clock_placeholders = [
    "@rate@"
    "@allowed_rates@"
    "@quantum@"
  ];
  plugin_placeholders = [
    "@plugin@"
    "@native_library@"
    "@compatibility_library@"
  ];
in
adapter {
  port = ports.flavors.session.audio;
  name = "pipewire";
  dependencies.machine_audio = type.adapter ports.flavors.audio.server;
  receivers = [ ports.preferences ];
  settings = structure "session pipewire" {
    compatibility = field compatibility { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      ...
    }:
    let
      inherit (node) clock;
      compatibility_package = settings.compatibility.package;
      allowed_rates = concatStringsSep " " (map toString clock.allowed_rates);
      clock_values = [
        (toString clock.rate)
        allowed_rates
        (toString clock.quantum)
      ];
      clock_configuration = writeText "10-clock.conf" (
        replaceStrings clock_placeholders clock_values (foreign_text "10-clock.conf")
      );
      compatibility_presence = compatibility_package != null;
      plugin_template =
        if compatibility_presence then
          foreign_text "compatibility_plugin.conf"
        else
          foreign_text "plugin.conf";
      compatibility_library =
        plugin_file:
        if compatibility_presence then
          "${compatibility_package}/${plugin_file}"
        else
          "";
      plugin_libraries =
        plugin_name:
        let
          plugin_file = "lib/alsa-lib/libasound_module_${plugin_name}_pipewire.so";
          plugin_values = [
            plugin_name
            "${pipewire}/${plugin_file}"
            (compatibility_library plugin_file)
          ];
        in
        replaceStrings plugin_placeholders plugin_values plugin_template;
      alsa_plugins = plugin_libraries "pcm" + plugin_libraries "ctl";
      alsa_devices = concatMapStrings alsa_inclusion alsa_definitions;
      alsa_configuration = writeText "asoundrc" (alsa_plugins + alsa_devices);
    in
    {
      interface.socket = {
        protocol = "pulseaudio";
        path = "pulse/native";
      };
      contributions = [
        (contribution ports.preferences {
          programs = [
            pipewire
            wireplumber
            pulseaudio
            pavucontrol
          ]
          ++ optional (node.outputs != [ ]) (output_switch node.outputs);
          files = [
            {
              path = ".config/pipewire/pipewire.conf.d/10-clock.conf";
              source = "${clock_configuration}";
            }
            {
              path = ".config/alsa/asoundrc";
              source = "${alsa_configuration}";
            }
          ];
          session.services.login = login_services;
          persistence.directories = [ ".local/state/wireplumber" ];
        })
      ];
    };
}
