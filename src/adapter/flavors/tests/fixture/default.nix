{ cymenixos, platform }:
let
  inherit (builtins)
    appendContext
    attrNames
    concatStringsSep
    elemAt
    filter
    getContext
    hasAttr
    head
    isString
    listToAttrs
    mapAttrs
    match
    parseDrvName
    readFile
    split
    storeDir
    ;
  inherit (cymenixos) contribution permission;
  desktop_role = permission.role "desktop" [
    (permission.grant permission.resources.graphics [ "use" ] { })
  ];
  system = {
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
      hierarchy.adapter = "linux";
      userland.adapter = "busybox";
      logging.adapter = "svlogd";
    };
    session.login = {
      adapter = "agetty";
      terminals = [ "ttyS0" ];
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
      account_services.adapter = "turnstile";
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
      instance_record = record: concatStringsSep "." record.path == path;
    in
    {
      inherit (assembly) errors;
      interface = assembly.outcome.interfaces.${path};
      contributions = assembly.outcome.contributions.${path};
      records = filter instance_record assembly.outcome.contribution_records;
    };
  key_segment = segment: isString segment && match "\\(.*\\)" segment == null;
  key_path = key: filter key_segment (split "\\." key);
  receiver_path = record: record.receiver_path or record.receiver.path;
  receiver_work =
    key: records:
    let
      receiver_presence = record: receiver_path record == key_path key;
    in
    (head (filter receiver_presence records)).value;
  alias_presence = hasAttr "aliases";
  shell_work = contributions: head (filter alias_presence contributions);
  contribution_value = record: record.value;
  implementation_values = outcome: map contribution_value outcome.contributions;
  program_name = program: program.pname or (parseDrvName program.name).name;
  program_names =
    contributions:
    map program_name (contribution.values [ "programs" ] contributions);
  entry_path = entry: entry.path;
  entry_paths =
    name: contributions:
    map entry_path (contribution.values [ name ] contributions);
  session_variables =
    contributions: contribution.values [ "session" "variables" ] contributions;
  file_source =
    path: contributions:
    let
      files = contribution.values [ "files" ] contributions;
      path_presence = file: file.path == path;
    in
    (head (filter path_presence files)).source;
  referenced_text =
    name: text:
    let
      path = head (match ".*(${storeDir}/[a-z0-9]+-${name}).*" text);
      context = getContext text;
      derivation_presence =
        derivation_path: match ".*-${name}[.]drv" derivation_path != null;
      derivation_paths = filter derivation_presence (attrNames context);
      context_entry = derivation_path: {
        name = derivation_path;
        value = context.${derivation_path};
      };
      file_context = listToAttrs (map context_entry derivation_paths);
    in
    readFile (appendContext path file_context);
  second_capture = captures: if captures == null then null else elemAt captures 1;
in
{
  inherit
    machine
    referenced_text
    desktop_flavor
    instance
    receiver_work
    shell_work
    implementation_values
    program_name
    program_names
    entry_paths
    session_variables
    file_source
    second_capture
    ;
}
