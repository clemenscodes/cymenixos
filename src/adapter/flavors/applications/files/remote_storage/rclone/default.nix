{
  core,
  ports,
  packages,
  account_home,
  ...
}:
let
  inherit (builtins) readFile replaceStrings;
  inherit (packages)
    coreutils
    fuse3
    lib
    psmisc
    rclone
    rclone-browser
    writeShellApplication
    ;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (lib) getExe optional toUpper;
  inherit (ports) preferences;
  inherit (ports.flavors.session) shell;
  inherit (ports.flavors.base) userspace_file_systems;
  inherit (ports.flavors.applications.files) manager;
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
  service_types.google_drive = readFile ./foreign_code/google_drive.conf;
  configuration_directory = "\${XDG_CONFIG_HOME:-$HOME/.config}/rclone";
  inherit (core.services) service;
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
    manager = type.option (type.adapter manager);
  };
  settings = structure "rclone" {
    secret_files = field secret_files { };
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
      manager_interface = dependencies.manager;
      manager_presence = manager_interface != null;
      aliases = {
        "${name}s" = "${manager_interface.command} \$${variable_prefix}_STORAGE";
        "${name}sync" = "${manager_interface.command} \$${variable_prefix}_SYNC";
      };
      shell_contribution = contribution shell { inherit aliases; };
      shell_contributions = optional manager_presence shell_contribution;
      configuration_program = writeShellApplication {
        name = "configure-${name}";
        runtimeInputs = [ coreutils ];
        text = ''
          configuration_directory="${configuration_directory}"
          configuration_file="${configuration_file}"
          replacement="$(mktemp "$configuration_file.XXXXXX")"
          mkdir --parents "$configuration_directory"
          umask 0077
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
            echo "Terminated every process that uses $storage"
          fi
          while fuser --mount "$storage"; do
            echo "Mount $storage is busy, waiting..."
            sleep 1
          done
          echo "Unmounting $storage"
          if ! fusermount3 --unmount "$storage"; then
            echo "Failed to unmount $storage" >&2
            exit 1
          fi
          echo "Successfully unmounted $storage"
        '';
      };
      mount_program = writeShellApplication {
        name = "mount-${name}";
        runtimeInputs = [
          rclone
          coreutils
          configuration_program
        ];
        text = ''
          storage="${storage_directory}"
          mkdir --parents "$storage"
          configure-${name}
          exec rclone --config "${configuration_file}" \
            mount ${name}_mount: "$storage"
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
            echo "Starting sync to $synchronization"
            if rclone \
              --config "${configuration_file}" \
              sync ${name}_crypt: "$synchronization" \
              --progress \
              --verbose \
              --check-first \
              --cutoff-mode soft \
              --transfers=4 \
              --bwlimit=8.5M; then
              echo "Sync completed. Waiting for 10 minutes..."
            else
              echo "Sync failed. Waiting for 10 minutes..." >&2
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
            fuse3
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
