{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    filter
    fromJSON
    head
    map
    match
    toJSON
    ;
  inherit (cymenixos) process;
  store_path = name: "/nix/store/a-${name}";
  text_packages = cymenixos.packages // {
    writeText = _: text: text;
    concatText = name: _: store_path name;
    writeShellApplication = application: application.text;
    buildEnv = environment: store_path environment.name;
    glibc_loader = {
      out = store_path "glibc-loader";
      bin = store_path "glibc-loader-bin";
    };
    iana-etc = store_path "iana-etc";
    util-linux = store_path "util-linux";
    iproute2 = store_path "iproute2";
    nix = store_path "nix";
    cymenixos = store_path "cymenixos";
  };
  text_linux = cymenixos.linux // {
    rescue_shell.program = store_path "rescue-shell";
    start_report.program = store_path "start-report";
    invocation_program.executable = toJSON;
  };
  composition = import ../. { inherit cymenixos; };
  text_composition = import ../. {
    cymenixos = cymenixos // {
      packages = text_packages;
      linux = text_linux;
    };
  };
  userland = {
    shell = {
      program = "/nix/store/a-shell/bin/sh";
      login.paths = [ "/bin/sh" ];
      refusal = "/nix/store/a-shell/bin/nologin";
    };
    packages = [ ];
    configuration_files = [ ];
    privileged_programs = [ ];
    commands = {
      memory_mount = process.invocation "/nix/store/a-mount/bin/mount" [ ];
      directory_creation = process.invocation "/nix/store/a-mkdir/bin/mk" [ ];
    };
  };
  marker_invocation = text: process.invocation "/bin/${text}" [ ];
  bootloader = {
    phases = {
      boot = [ (marker_invocation "bootloader-boot") ];
      signature = [ (marker_invocation "bootloader-signature") ];
    };
  };
  root_offer = value: {
    path = [ "provider" ];
    entry_names = { };
    inherit value;
  };
  composition_root =
    library: bootloader_choice: root_values:
    library.root {
      offers = map root_offer root_values;
      inherit userland;
      init_program = "/init";
      flavor = "desktop";
      bootloader_offers =
        if bootloader_choice == null then [ ] else [ (root_offer bootloader_choice) ];
    };
  root_outcome = composition_root composition;
  text_root_outcome = composition_root text_composition;
  offered_values = [
    {
      accounts = [
        {
          name = "alice";
          home = "/home/alice";
          shell = "/bin/zsh";
          identifier = 1000;
          groups = [ ];
        }
      ];
      groups = [ "audio" ];
      session_variables = [
        {
          name = "EDITOR";
          value = "vi";
        }
      ];
    }
    {
      groups = [ "audio" ];
      host_names = {
        sources = [ "mdns" ];
        tables = [ "/etc/hosts.d/machine" ];
      };
    }
  ];
  phase_value = {
    phases = {
      preparation = [ (marker_invocation "preparation") ];
      start = [ (marker_invocation "start") ];
      transition = [ (marker_invocation "transition") ];
      home_activation = [ (marker_invocation "home-activation") ];
      completion = [ (marker_invocation "completion") ];
      provisioning = [ (marker_invocation "provisioning") ];
      boot = [ (marker_invocation "boot") ];
      signature = [ (marker_invocation "signature") ];
    };
    mounts = [
      {
        mount_point = "/boot/efi";
        invocations = [ (marker_invocation "mount-efi") ];
      }
      {
        mount_point = "/boot";
        invocations = [ (marker_invocation "mount-boot") ];
      }
    ];
  };
  entry_names = result: map (entry: entry.name) result.entries;
  named_entry =
    result: name:
    let
      name_presence = entry: entry.name == name;
    in
    head (filter name_presence result.entries);
  configuration_entries =
    result: fromJSON (named_entry result "configuration.json").path;
  managed_entry =
    root_values: path:
    let
      managed_entries = configuration_entries (text_root_outcome null root_values);
      path_presence = entry: entry.path == path;
    in
    head (filter path_presence managed_entries);
  program_arguments = result: name: fromJSON (named_entry result name).path;
  argument_text = argument: argument.text or "<${argument.parameter_name}>";
  command_line =
    invocation:
    concatStringsSep " " (
      [ invocation.program ] ++ map argument_text invocation.arguments
    );
  program_lines =
    result: name: map command_line (program_arguments result name).invocations;
  marker_presence = line: match "/bin/[a-z-]+" line != null;
  activation_presence =
    line: line == "/nix/store/a-cymenixos/bin/cymenixos activate <init>";
  phase_marker_presence = line: marker_presence line || activation_presence line;
  phase_result = text_root_outcome bootloader [ phase_value ];
  phase_lines =
    name: filter phase_marker_presence (program_lines phase_result name);
  session_program_text =
    root_values:
    let
      inherit (cymenixos.linux.paths) graphical_session_program;
      session_entry = managed_entry root_values graphical_session_program;
    in
    session_entry.target;
  profile_text = (managed_entry [ ] "/etc/profile").source;
  start_program = "/nix/store/a-start/bin/start";
  start_line_presence =
    text: match "(.*\n)?\"${start_program}\" &\nwait\n.*" text != null;
in
[
  {
    name =
      "the activation mounts the memory and the files of the kernel "
      + "before it activates the generation";
    outcome = program_lines (text_root_outcome null [ ]) "activation";
    expectation = [
      "/nix/store/a-mount/bin/mount /run"
      "/nix/store/a-mkdir/bin/mk /tmp"
      "/nix/store/a-mount/bin/mount /tmp"
      "/nix/store/a-mkdir/bin/mk /dev/shm"
      "/nix/store/a-mount/bin/mount /dev/shm"
      "/nix/store/a-mkdir/bin/mk /dev/pts"
      (
        "/nix/store/a-util-linux/bin/mount --types devpts "
        + "--options mode=0620,ptmxmode=0666 devpts /dev/pts"
      )
      "/nix/store/a-util-linux/bin/mount --types cgroup2 none /sys/fs/cgroup"
      "/nix/store/a-util-linux/bin/mount --types pstore pstore /sys/fs/pstore"
      (
        "/nix/store/a-util-linux/bin/mount --types securityfs "
        + "securityfs /sys/kernel/security"
      )
      "/nix/store/a-cymenixos/bin/cymenixos activate <init>"
    ];
  }
  {
    name = "the activation follows the preparation and the activation of the generation";
    outcome = phase_lines "activation";
    expectation = [
      "/bin/preparation"
      "/nix/store/a-cymenixos/bin/cymenixos activate <init>"
    ];
  }
  {
    name =
      "the start raises the loopback and writes the cache of the loader "
      + "before the transition";
    outcome = program_lines (text_root_outcome null [ ]) "start";
    expectation = [
      "/nix/store/a-mkdir/bin/mk /run/lock"
      "/nix/store/a-iproute2/bin/ip link set dev lo up"
      (
        "/nix/store/a-glibc-loader-bin/bin/ldconfig "
        + "-f /etc/ld.so.conf -C /etc/ld.so.cache"
      )
    ];
  }
  {
    name =
      "the start follows the mounts, the start of the offers, the transition "
      + "and the completion";
    outcome = phase_lines "start";
    expectation = [
      "/bin/mount-boot"
      "/bin/mount-efi"
      "/bin/start"
      "/bin/transition"
      "/bin/home-activation"
      "/bin/completion"
    ];
  }
  {
    name =
      "the activation hands over to the start of its generation, the start to the init, "
      + "and both rescue into the rescue shell";
    outcome =
      let
        activation = program_arguments (text_root_outcome null [ ]) "activation";
        start = program_arguments (text_root_outcome null [ ]) "start";
      in
      {
        activation_handoff = command_line activation.handoff;
        start_handoff = command_line start.handoff;
        activation_rescue = command_line activation.rescue;
        start_rescue = command_line start.rescue;
      };
    expectation = {
      activation_handoff = "/nix/store/a-cymenixos/bin/cymenixos start";
      start_handoff = "/init";
      activation_rescue = "/nix/store/a-rescue-shell";
      start_rescue = "/nix/store/a-rescue-shell";
    };
  }
  {
    name = "the switch follows the preparation, the transition and the completion";
    outcome = phase_lines "switch";
    expectation = [
      "/bin/preparation"
      "/bin/transition"
      "/bin/home-activation"
      "/bin/completion"
    ];
  }
  {
    name =
      "the switch raises the loopback and writes the cache of the loader "
      + "before the transition";
    outcome = program_lines (text_root_outcome null [ ]) "switch";
    expectation = [
      "/nix/store/a-mkdir/bin/mk /run/lock"
      "/nix/store/a-iproute2/bin/ip link set dev lo up"
      (
        "/nix/store/a-glibc-loader-bin/bin/ldconfig "
        + "-f /etc/ld.so.conf -C /etc/ld.so.cache"
      )
    ];
  }
  {
    name =
      "the work of the init comes after the work of every offer, "
      + "filled with the defaults of the channel root";
    outcome =
      let
        init_value.phases.transition = [ (marker_invocation "init-transition") ];
        result = text_composition.root {
          offers = map root_offer [ phase_value ];
          init_offer = root_offer init_value;
          inherit userland;
          bootloader_offers = [ (root_offer bootloader) ];
          init_program = "/init";
          flavor = "desktop";
        };
      in
      filter phase_marker_presence (program_lines result "switch");
    expectation = [
      "/bin/preparation"
      "/bin/transition"
      "/bin/init-transition"
      "/bin/home-activation"
      "/bin/completion"
    ];
  }
  {
    name =
      "the boot follows the provisioning, then the boot of the offers "
      + "and of the bootloader";
    outcome = phase_lines "boot";
    expectation = [
      "/bin/provisioning"
      "/bin/boot"
      "/bin/bootloader-boot"
    ];
  }
  {
    name = "the signature follows the signature of the offers and of the bootloader";
    outcome = phase_lines "signature";
    expectation = [
      "/bin/signature"
      "/bin/bootloader-signature"
    ];
  }
  {
    name = "a root without a bootloader has seven entries, its tree among them";
    outcome = entry_names (root_outcome null [ ]);
    expectation = [
      "activation"
      "start"
      "switch"
      "configuration.json"
      "tree"
      "accounts.json"
      "groups.json"
    ];
  }
  {
    name = "a root with a bootloader has the programs boot and signature as well";
    outcome = entry_names (root_outcome bootloader [ ]);
    expectation = [
      "activation"
      "start"
      "switch"
      "configuration.json"
      "tree"
      "accounts.json"
      "groups.json"
      "boot"
      "signature"
    ];
  }
  {
    name = "offered accounts, groups and variables retain the entries";
    outcome = entry_names (root_outcome null offered_values);
    expectation = entry_names (root_outcome null [ ]);
  }
  {
    name = "offered accounts, groups and variables yield no error";
    outcome = (root_outcome null offered_values).errors;
    expectation = [ ];
  }
  {
    name = "the accounts of the root join every group a membership names";
    outcome =
      let
        membership_value = {
          memberships = [
            {
              account = "alice";
              group = "video";
            }
          ];
        };
        result = text_root_outcome null (offered_values ++ [ membership_value ]);
        records = fromJSON (named_entry result "accounts.json").path;
      in
      map (record: { inherit (record) name groups; }) records;
    expectation = [
      {
        name = "alice";
        groups = [ "video" ];
      }
    ];
  }
  {
    name = "the program of the graphical session does nothing without a offer";
    outcome = start_line_presence (session_program_text [ ]);
    expectation = false;
  }
  {
    name = "the program of the graphical session runs every offered program";
    outcome = start_line_presence (session_program_text [
      { graphical_session_programs = [ start_program ]; }
    ]);
    expectation = true;
  }
  {
    name = "a graphical session reports what its start went on without";
    outcome =
      match ".*\"/nix/store/a-start-report\" &.*" (session_program_text [
        { graphical_session_programs = [ start_program ]; }
      ]) != null;
    expectation = true;
  }
  {
    name = "the profile of the machine sets the path of the programs and reads no home";
    outcome = profile_text;
    expectation = ''
      export PATH="/usr/local/bin:/usr/bin"
    '';
  }
]
