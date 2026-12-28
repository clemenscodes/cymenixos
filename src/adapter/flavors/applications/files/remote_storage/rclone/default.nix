{ cymenixos, ... }:
let
  inherit (cymenixos)
    account_home
    adapter
    error
    packages
    ports
    structure
    type
    ;
  inherit (builtins)
    concatMap
    listToAttrs
    readFile
    replaceStrings
    ;
  inherit (packages)
    coreutils
    lib
    psmisc
    rclone
    rclone-browser
    util-linux
    writeShellApplication
    ;
  inherit (structure) field option_field;
  inherit (lib)
    boolToString
    concatMapStrings
    fixedWidthNumber
    getExe
    optional
    optionals
    optionalString
    toUpper
    ;
  inherit (ports.flavors.base) userspace_file_systems;
  inherit (ports.flavors.applications.files) manager;
  inherit (cymenixos.selection) default_interface;
  inherit (cymenixos.process.structures) duration;
  inherit (cymenixos.services) service;
  inherit (cymenixos.secrets.structures) secret;
  client_secrets = structure "rclone client" {
    identifier = field secret { };
    secret = field secret { };
  };
  encryption_secrets = structure "rclone encryption" {
    password = field secret { };
    salt = field secret { };
  };
  secrets = structure "rclone secrets" {
    client = field client_secrets { };
    token = field secret { };
    encryption = option_field encryption_secrets;
  };
  cache_modes = type.enumeration [
    "minimal"
    "writes"
    "full"
  ];
  cache_directories = type.enumeration [
    "cache"
    "runtime"
  ];
  cache = structure "rclone cache" {
    mode = field (type.option cache_modes) { default = null; };
    size = option_field type.text;
    directory = field cache_directories { default = "cache"; };
  };
  polling = structure "rclone polling" {
    interval = field duration { default.milliseconds = 60000; };
  };
  check_orders = type.enumeration [
    "interleaving"
    "precedence"
  ];
  synchronization = structure "rclone synchronization" {
    transfers = field type.integer { default = 4; };
    bandwidth = option_field type.text;
    checks = field check_orders { default = "interleaving"; };
  };
  service_types.google_drive = readFile ./foreign_code/google_drive.conf;
  configuration_directory = "\${XDG_CONFIG_HOME:-$HOME/.config}/rclone";
  file_name_encryptions = {
    standard = "standard";
    obfuscation = "obfuscate";
  };
  seconds_text =
    interval:
    let
      inherit (interval) milliseconds;
      whole_seconds = milliseconds / 1000;
      fraction = milliseconds - whole_seconds * 1000;
      fraction_text = fixedWidthNumber 3 fraction;
    in
    if fraction == 0 then
      toString whole_seconds
    else
      "${toString whole_seconds}.${fraction_text}";
  argument_line = argument: " \\\n  ${argument}";
  secret_line = name: file: ''
    ${name}="$(cat "${file}")"
  '';
  encryption_error = error.absence.field {
    path = [
      "adapters"
      "rclone"
      "secrets"
      "encryption"
    ];
    structure_name = "rclone secrets";
  };
in
adapter {
  port = ports.flavors.applications.files.remote_storage;
  name = "rclone";
  kernel_interfaces = [ "linux" ];
  realizations = [ "home" ];
  dependencies = {
    file_systems = type.adapter userspace_file_systems;
    secrets = type.required_map (type.adapter ports.flavors.security.secrets);
    managers = type.map (type.adapter manager);
  };
  settings = structure "rclone" {
    secrets = field secrets { };
    cache = field cache { default = { }; };
    polling = field polling { default = { }; };
    synchronization = field synchronization { default = { }; };
    browser = field type.boolean { default = false; };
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
      inherit (node) name mount encryption;
      node_synchronization = node.synchronization;
      inherit (settings.secrets) client token;
      stated_encryption = settings.secrets.encryption;
      encryption_presence = encryption != null;
      encryption_secret_presence = stated_encryption != null;
      encryption_configuration = encryption_presence && encryption_secret_presence;
      stated_secret =
        path: secret_name: file:
        cymenixos.secrets.reading {
          publications = dependencies.secrets;
          path = [
            "adapters"
            "rclone"
            "secrets"
          ]
          ++ path;
          name = "rclone/${name}/${secret_name}";
          source = file;
          owner = entries.user;
        };
      identifier_secret = stated_secret [
        "client"
        "identifier"
      ] "client_identifier" client.identifier;
      client_secret = stated_secret [
        "client"
        "secret"
      ] "client_secret" client.secret;
      token_secret = stated_secret [ "token" ] "token" token;
      password_secret = stated_secret [
        "encryption"
        "password"
      ] "encryption_password" stated_encryption.password;
      salt_secret = stated_secret [
        "encryption"
        "salt"
      ] "encryption_salt" stated_encryption.salt;
      account_secrets = [
        identifier_secret
        client_secret
        token_secret
      ]
      ++ optionals encryption_configuration [
        password_secret
        salt_secret
      ];
      mount_presence = mount != null;
      synchronization_presence = node_synchronization != null;
      home = account_home entries.user;
      configuration_file = "${configuration_directory}/${name}.conf";
      variable_prefix = toUpper name;
      files_remote = "${name}_files";
      encrypted_remote = if encryption_configuration then "${name}_crypt" else name;
      crypt_text =
        replaceStrings
          [
            "@file_name_encryption@"
            "@directory_name_encryption@"
          ]
          [
            (
              if encryption.file_names == null then
                "off"
              else
                file_name_encryptions.${encryption.file_names}
            )
            (boolToString encryption.directory_names)
          ]
          (readFile ./foreign_code/crypt.conf);
      remote_template =
        service_types.${node.service}
        + optionalString encryption_configuration crypt_text
        + readFile ./foreign_code/files.conf;
      remote_text =
        replaceStrings
          [
            "@name@"
            "@remote@"
            "@client_identifier@"
            "@client_secret@"
            "@token@"
            "@encryption_password@"
            "@encryption_salt@"
          ]
          [
            name
            encrypted_remote
            "$client_identifier"
            "$client_secret"
            "$token"
            "$encryption_password"
            "$encryption_salt"
          ]
          remote_template;
      encryption_lines = optionalString encryption_configuration (
        secret_line "encryption_password" password_secret.path
        + secret_line "encryption_salt" salt_secret.path
      );
      default_manager = default_interface dependencies.managers;
      manager_application = default_manager.application or null;
      manager_presence = manager_application != null;
      alias_entry = alias: variable: {
        name = alias;
        value = "${manager_application.command} \$${variable}";
      };
      mount_variable = "${variable_prefix}_STORAGE";
      synchronization_variable = "${variable_prefix}_SYNC";
      mount_aliases = optional (mount_presence && mount.alias != null) (
        alias_entry mount.alias mount_variable
      );
      synchronization_aliases = optional (
        synchronization_presence && node_synchronization.alias != null
      ) (alias_entry node_synchronization.alias synchronization_variable);
      alias_entries = optionals manager_presence (
        mount_aliases ++ synchronization_aliases
      );
      aliases = listToAttrs alias_entries;
      configuration_program = writeShellApplication {
        name = "configure-${name}";
        runtimeInputs = [ coreutils ];
        text = ''
          configuration_directory="${configuration_directory}"
          configuration_file="${configuration_file}"
          umask 0077
          mkdir --parents "$configuration_directory"
          replacement="$(mktemp "$configuration_file.XXXXXX")"
        ''
        + secret_line "client_identifier" identifier_secret.path
        + secret_line "client_secret" client_secret.path
        + secret_line "token" token_secret.path
        + encryption_lines
        + ''
          cat > "$replacement" <<CONFIGURATION
          ${remote_text}CONFIGURATION
          mv --force "$replacement" "$configuration_file"
        '';
      };
      storage_directory = "$HOME/${mount.location}";
      inherit (dependencies.file_systems.commands) unmounting;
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
          if ! ${unmounting} "$storage"; then
            echo "error: unmount-${name}: $storage still mounted" >&2
            exit 1
          fi
          echo "unmount-${name}: unmounted $storage"
        '';
      };
      cache_size_arguments = optional (
        settings.cache.size != null
      ) "--vfs-cache-max-size ${settings.cache.size}";
      cache_directory_arguments = optional (
        settings.cache.directory == "runtime"
      ) "--cache-dir \"$XDG_RUNTIME_DIR\"";
      mount_arguments = [
        "--vfs-cache-mode ${
          if settings.cache.mode == null then "off" else settings.cache.mode
        }"
      ]
      ++ cache_size_arguments
      ++ [
        "--poll-interval ${toString settings.polling.interval.milliseconds}ms"
      ]
      ++ cache_directory_arguments;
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
            ${unmounting} --lazy "$storage"
          fi
          mkdir --parents "$storage"
          configure-${name}
          until rclone --config "${configuration_file}" about ${name}:; do
            echo "error: mount-${name}: no response, retry in 30s" >&2
            sleep 30
          done
          exec rclone --config "${configuration_file}" \
            mount ${files_remote}: "$storage"${concatMapStrings argument_line mount_arguments}
        '';
      };
      synchronization_settings = settings.synchronization;
      synchronization_directory = "$HOME/${node_synchronization.location}";
      endpoints = {
        download = ''${files_remote}: "$synchronization"'';
        upload = ''"$synchronization" ${files_remote}:'';
      };
      bandwidth_arguments = optional (
        synchronization_settings.bandwidth != null
      ) "--bwlimit=${synchronization_settings.bandwidth}";
      check_arguments = optional (
        synchronization_settings.checks == "precedence"
      ) "--check-first";
      synchronization_arguments = [
        "--progress"
        "--verbose"
      ]
      ++ check_arguments
      ++ [ "--transfers=${toString synchronization_settings.transfers}" ]
      ++ bandwidth_arguments;
      interval_text = seconds_text node_synchronization.interval;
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
              sync ${
                endpoints.${node_synchronization.direction}
              }${concatMapStrings argument_line synchronization_arguments}; then
              echo "sync-${name}: synchronized, next in ${interval_text}s"
            else
              echo "error: sync-${name}: rclone failed, retry in ${interval_text}s" >&2
            fi
            sleep ${interval_text}
          done
        '';
      };
      browser_programs = optional settings.browser rclone-browser;
      mount_programs = optionals mount_presence [
        mount_program
        unmount_program
      ];
      synchronization_programs = optional synchronization_presence synchronization_program;
      mount_variables = optional mount_presence {
        name = mount_variable;
        value = "${home}/${mount.location}";
      };
      synchronization_variables = optional synchronization_presence {
        name = synchronization_variable;
        value = "${home}/${node_synchronization.location}";
      };
      mount_services = optional mount_presence (
        service "rclone_${name}" (getExe mount_program)
      );
      synchronization_services = optional synchronization_presence (
        service "rclone_${name}_synchronization" (getExe synchronization_program)
      );
      synchronization_directories = optional synchronization_presence node_synchronization.location;
      encryption_errors = optional (
        encryption_presence && !encryption_secret_presence
      ) encryption_error;
    in
    {
      errors = encryption_errors ++ concatMap (stated: stated.errors) account_secrets;
      interface = {
        inherit aliases;
        realization.home = [
          {
            programs = [
              rclone
              configuration_program
            ]
            ++ browser_programs
            ++ mount_programs
            ++ synchronization_programs;
            secrets = map (stated: stated.offer) account_secrets;
            session = {
              variables = mount_variables ++ synchronization_variables;
              services.login = mount_services ++ synchronization_services;
            };
            persistence.directories = synchronization_directories;
          }
        ];
      };
    };
}
