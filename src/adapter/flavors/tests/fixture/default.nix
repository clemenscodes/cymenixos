{ cymenixos, platform }:
let
  inherit (builtins)
    attrNames
    elemAt
    filter
    hasAttr
    head
    mapAttrs
    parseDrvName
    removeAttrs
    ;
  inherit (cymenixos) permission;
  desktop_role = permission.role "desktop" [
    (permission.grant permission.resources.graphics [ "use" ] { })
  ];
  system = {
    platform.adapter = "linux";
    users = {
      adapter = "account_database";
      accounts = {
        alice = { };
        bob = { };
      };
    };
    hardware = {
      disks.system.serial = "cymenixos-system";
      firmware.platform.adapter = "libreboot";
      processor.adapter = "amd";
    };
    startup.bootloader = {
      adapter = "grub_libreboot";
      menu.timeout = 1;
    };
    storage = {
      adapter = "linux";
      root = {
        pool = "system";
        partition = "root";
      };
      pools.system = {
        adapter = "gpt";
        disks = [ "system" ];
        partitions.root = {
          position = 1;
          filesystem.adapter = "ext4";
        };
      };
      disks.adapter = "image";
    };
  };
  console_flavor = applications: {
    startup = {
      kernel.adapter = "linux";
      initramfs.adapter = "cpio";
      init.adapter = "runit";
    };
    base = {
      userland.adapter = "busybox";
      logging.adapter = "svlogd";
    };
    security = {
      authentication.stack.adapter = "linux_pam";
      secrets = {
        adapter = [ "age" ];
        adapters.age.decryption.identity_file = "/etc/cymenixos/identities";
      };
    };
    session.login = {
      adapter = "agetty";
      adapters.agetty.terminals = [ "ttyS0" ];
    };
    identity.host_name = {
      adapter = "linux";
      name = "cymenixos";
    };
    inherit applications;
  };
  flavor_value =
    applications: flavor:
    let
      base_flavor = console_flavor applications;
      scope_value = name: value: (base_flavor.${name} or { }) // value;
    in
    base_flavor // mapAttrs scope_value flavor;
  machine =
    {
      applications ? { },
      flavor ? { },
      alice ? { },
    }:
    platform.machine {
      inherit system;
      flavors = {
        default_flavor = "console";
        console = flavor_value applications flavor;
      };
      preferences.alice = alice;
    };
  desktop_flavor = desktop: {
    services.message_bus.adapter = "dbus";
    audio.server.adapter = "pipewire";
    security = {
      realtime_priority.adapter = "rtkit";
      authorization = {
        adapter = "polkit";
        accounts = {
          alice.roles = [ desktop_role ];
          bob.roles = [ desktop_role ];
        };
      };
      authentication.stack.adapter = "linux_pam";
    };
    input.keyboard = {
      adapter = "xkb";
      layout = "de";
    };
    applications.files.directories.adapter = "xdg_user_dirs";
    session = {
      login.adapter = "elogind";
      account_services.adapter = "runit";
      audio.adapter = "pipewire";
      inherit desktop;
    };
  };
  role_key = scope: key: if scope == null then key else "${scope}.${key}";
  instance_path =
    user: scope: key:
    "preferences.${user}.flavors.console.${role_key scope key}";
  instance =
    {
      key,
      applications ? { },
      flavor ? { },
      alice ? { },
      user ? "alice",
      scope ? "applications",
    }:
    let
      assembly = machine { inherit applications flavor alice; };
      path = instance_path user scope key;
    in
    {
      inherit (assembly) errors;
      interface = assembly.outcome.interfaces.${path};
      realization = assembly.outcome.filled_realizations.${path} or null;
    };
  initialization_presence = hasAttr "initialization";
  shell_work = shell_values: head (filter initialization_presence shell_values);
  text_presence = texts: language: texts.${language} != null;
  shell_languages = texts: filter (text_presence texts) (attrNames texts);
  program_name = program: program.pname or (parseDrvName program.name).name;
  program_names =
    home_values:
    map program_name (cymenixos.linux.field_values [ "programs" ] home_values);
  entry_path = entry: entry.path;
  entry_paths =
    name: home_values:
    map entry_path (cymenixos.linux.field_values [ name ] home_values);
  session_variables =
    home_values: cymenixos.linux.field_values [ "session" "variables" ] home_values;
  file_source =
    path: home_values:
    let
      files = cymenixos.linux.field_values [ "files" ] home_values;
      path_presence = file: file.path == path;
    in
    (head (filter path_presence files)).source;
  second_capture = captures: if captures == null then null else elemAt captures 1;
  secret = ./secret.age;
  unclaimed_secret = ./unknown_secret.txt;
  secret_adapter = cymenixos.tree.nodes."flavors/security/secrets".adapters.age;
  secret_publication =
    removeAttrs
      (secret_adapter.implementation {
        node = cymenixos.filling {
          type = cymenixos.tree.nodes."flavors/security/secrets".port.settings;
          value = { };
        };
        settings = cymenixos.filling {
          type = secret_adapter.settings;
          value = { };
        };
        dependencies = { };
      }).interface
      [ "realization" ];
  secret_publications.age = secret_publication // {
    claims = [ "${secret}" ];
  };
  published_secret =
    account: name: "${secret_publication.account_directory}/${account}/${name}";
in
{
  inherit
    machine
    desktop_flavor
    instance
    shell_work
    shell_languages
    program_name
    program_names
    entry_paths
    session_variables
    file_source
    second_capture
    secret
    unclaimed_secret
    secret_publications
    published_secret
    ;
}
