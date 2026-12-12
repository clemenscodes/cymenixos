{ cymenixos, ... }:
let
  inherit (cymenixos)
    account_home
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (builtins) readFile replaceStrings;
  inherit (packages)
    coreutils
    lib
    psmisc
    rclone
    rclone-browser
    util-linux
    writeShellApplication
    ;
  inherit (structure) field;
  inherit (lib) getExe optional toUpper;
  inherit (ports) preferences;
  inherit (ports.flavors.session) shell;
  inherit (ports.flavors.base) userspace_file_systems;
  inherit (ports.flavors.applications.files) manager;
  inherit (cymenixos.selection) default_interface;
  client_files = structure "rclone client" {
    identifier = field type.text { };
    secret = field type.text { };
  };
  encryption_files = structure "rclone encryption" {
    password = field type.text { };
    salt = field type.text { };
  };
  secret_files = structure "rclone secret files" {
    client = field client_files { };
    token = field type.text { };
    encryption = field encryption_files { };
  };
  cache_modes = type.enumeration [
    "off"
    "minimal"
    "writes"
    "full"
  ];
  cache = structure "rclone cache" {
    mode = field cache_modes { default = "full"; };
    size = field type.text { default = "256M"; };
  };
  polling = structure "rclone polling" {
    interval = field duration { default.milliseconds = 600000; };
  };
  inherit (cymenixos.process.structures) duration;
  service_types.google_drive = readFile ./foreign_code/google_drive.conf;
  configuration_directory = "\${XDG_CONFIG_HOME:-$HOME/.config}/rclone";
  inherit (cymenixos.services) service;
in
adapter {
  port = ports.flavors.applications.files.remote_storage;
  name = "rclone";
  receivers = [
    preferences
    shell
  ];
  dependencies = {
    file_systems = type.adapter userspace_file_systems;
    managers = type.map (type.adapter manager);
  };
  settings = structure "rclone" {
    secret_files = field secret_files { };
    cache = field cache { default = { }; };
    polling = field polling { default = { }; };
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
      inherit (node) name;
      inherit (settings.secret_files) client token encryption;
      home = account_home entries.user;
      storage_location = ".local/share/storage/${name}";
      synchronization_location = ".local/share/sync/${name}";
      storage_directory = "$HOME/${storage_location}";
      synchronization_directory = "$HOME/${synchronization_location}";
      configuration_file = "${configuration_directory}/${name}.conf";
      variable_prefix = toUpper name;
      remote_text =
        replaceStrings
          [
            "@name@"
            "@client_identifier@"
            "@client_secret@"
            "@token@"
            "@encryption_password@"
            "@encryption_salt@"
          ]
          [
            name
            "$client_identifier"
            "$client_secret"
            "$token"
            "$encryption_password"
            "$encryption_salt"
          ]
          (service_types.${node.service} + readFile ./foreign_code/crypt.conf);
      manager = default_interface dependencies.managers;
      manager_application = manager.application or null;
      manager_presence = manager_application != null;
      aliases = {
        "${name}s" = "${manager_application.command} \$${variable_prefix}_STORAGE";
        "${name}sync" = "${manager_application.command} \$${variable_prefix}_SYNC";
      };
      shell_contribution = contribution shell { inherit aliases; };
      shell_contributions = optional manager_presence shell_contribution;
      configuration_program = writeShellApplication {
        name = "configure-${name}";
        runtimeInputs = [ coreutils ];
        text = ''
          configuration_directory="${configuration_directory}"
          configuration_file="${configuration_file}"
          umask 0077
          mkdir --parents "$configuration_directory"
          replacement="$(mktemp "$configuration_file.XXXXXX")"
          client_identifier="$(cat "${client.identifier}")"
          client_secret="$(cat "${client.secret}")"
          token="$(cat "${token}")"
          encryption_password="$(cat "${encryption.password}")"
          encryption_salt="$(cat "${encryption.salt}")"
          cat > "$replacement" <<CONFIGURATION
          ${remote_text}CONFIGURATION
          mv --force "$replacement" "$configuration_file"
        '';
      };
      unmount_program = writeShellApplication {
        name = "unmount-${name}";
        runtimeInputs = [
          psmisc
          coreutils
        ];
        text = ''
          storage="${storage_directory}"
          if fuser --ismountpoint --kill -SIGTERM --mount "$storage"; then
            echo "unmount-${name}: processes on $storage terminated"
          fi
          seconds=0
          while fuser --mount "$storage"; do
            if [ "$seconds" -ge 15 ]; then
              echo "error: unmount-${name}: $storage busy after 15s" >&2
              exit 1
            fi
            if [ "$seconds" -eq 10 ]; then
              if fuser --kill --mount "$storage"; then
                echo "unmount-${name}: processes on $storage killed after 10s"
              fi
            fi
            echo "unmount-${name}: $storage busy"
            seconds=$((seconds + 1))
            sleep 1
          done
          if ! fusermount3 --unmount "$storage"; then
            echo "error: unmount-${name}: $storage still mounted" >&2
            exit 1
          fi
          echo "unmount-${name}: unmounted $storage"
        '';
      };
      mount_program = writeShellApplication {
        name = "mount-${name}";
        runtimeInputs = [
          rclone
          coreutils
          configuration_program
          util-linux
        ];
        text = ''
          storage="${storage_directory}"
          if findmnt --mountpoint "$storage" > /dev/null && [ ! -d "$storage" ]; then
            echo "mount-${name}: $storage is a mount without its process, unmounted"
            fusermount3 -u -z "$storage"
          fi
          mkdir --parents "$storage"
          configure-${name}
          until rclone --config "${configuration_file}" about ${name}:; do
            echo "error: mount-${name}: no response, retry in 30s" >&2
            sleep 30
          done
          exec rclone --config "${configuration_file}" \
            mount ${name}_mount: "$storage" \
            --vfs-cache-mode ${settings.cache.mode} \
            --vfs-cache-max-size ${settings.cache.size} \
            --poll-interval ${toString settings.polling.interval.milliseconds}ms \
            --cache-dir "$XDG_RUNTIME_DIR"
        '';
      };
      synchronization_program = writeShellApplication {
        name = "sync-${name}";
        runtimeInputs = [
          rclone
          coreutils
          configuration_program
        ];
        text = ''
          synchronization="${synchronization_directory}"
          mkdir --parents "$synchronization"
          configure-${name}
          while true; do
            if rclone \
              --config "${configuration_file}" \
              sync ${name}_crypt: "$synchronization" \
              --progress \
              --verbose \
              --check-first \
              --cutoff-mode soft \
              --transfers=4 \
              --bwlimit=8.5M; then
              echo "sync-${name}: synchronized, next in 10min"
            else
              echo "error: sync-${name}: rclone failed, retry in 10min" >&2
            fi
            sleep 600
          done
        '';
      };
    in
    {
      contributions = [
        (contribution preferences {
          programs = [
            rclone
            rclone-browser
            mount_program
            unmount_program
            synchronization_program
          ];
          session = {
            variables = [
              {
                name = "${variable_prefix}_STORAGE";
                value = "${home}/${storage_location}";
              }
              {
                name = "${variable_prefix}_SYNC";
                value = "${home}/${synchronization_location}";
              }
            ];
            services.login = [
              (service "rclone_${name}" (getExe mount_program))
              (service "rclone_${name}_synchronization" (getExe synchronization_program))
            ];
          };
          persistence.directories = [ synchronization_location ];
        })
      ]
      ++ shell_contributions;
    };
}
