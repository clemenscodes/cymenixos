{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) field_values;
  inherit (builtins)
    concatMap
    elem
    filter
    genericClosure
    head
    isString
    length
    match
    readFile
    split
    ;
  inherit (cymenixos)
    adapter
    error
    ports
    process
    table
    type
    ;
  inherit (cymenixos.linux) invocation_program root_composition;
  inherit (cymenixos.packages)
    busybox
    coreutils
    execline
    gnugrep
    kexec-tools
    lib
    linkFarm
    runit
    util-linux
    writeShellApplication
    ;
  inherit (lib)
    fixedWidthNumber
    hiPrio
    last
    optional
    optionals
    takeEnd
    unique
    ;
  inherit (table) identity item_key;
  seconds_text =
    duration:
    let
      inherit (duration) milliseconds;
      whole_seconds = milliseconds / 1000;
      remainder = milliseconds - whole_seconds * 1000;
      fraction = fixedWidthNumber 3 remainder;
    in
    if remainder == 0 then
      toString whole_seconds
    else
      "${toString whole_seconds}.${fraction}";
  shutdown_invocations =
    termination:
    import ./shutdown {
      inherit
        busybox
        coreutils
        kexec-tools
        process
        util-linux
        ;
      termination_delay = seconds_text termination.delay;
    };
  kernel_restart_probe = writeShellApplication {
    name = "kernel-restart-probe";
    runtimeInputs = [ gnugrep ];
    text = ''
      if [ ! -f /etc/runit/3 ]; then
        exit 1
      fi
      grep --quiet kexec_loaded /etc/runit/3
    '';
  };
  supervision_path = name: "/run/runit/supervise.${name}";
  directory_invocation =
    arguments: process.invocation "${coreutils}/bin/mkdir" arguments;
  service_path = "/run/runit/service";
  log_presence = service: service.log != null;
  log_directory = logging: service: "${logging.directory}/${service.log.name}";
  merged_invocation =
    invocation:
    let
      stream_arguments = map process.argument.text [
        "-c"
        "2"
        "1"
        invocation.program
      ];
    in
    invocation
    // {
      program = "${execline.bin}/bin/fdmove";
      arguments = stream_arguments ++ invocation.arguments;
    };
  recorder_invocation =
    logging: service:
    let
      inherit (logging) recorder;
      directory = log_directory logging service;
      directory_argument = process.argument.text directory;
    in
    recorder
    // {
      arguments = recorder.arguments ++ [ directory_argument ];
    };
  finish_program =
    restart_delay:
    writeShellApplication {
      name = "finish";
      runtimeInputs = [ coreutils ];
      runtimeEnv.RESTART_DELAY = seconds_text restart_delay;
      text = readFile ./finish.sh;
    };
  finish_files =
    restart_delay:
    optional (restart_delay != null) "${finish_program restart_delay}/bin/finish";
  farm_entry = name: path: { inherit name path; };
  readiness_program = writeShellApplication {
    name = "readiness";
    runtimeInputs = [ runit ];
    text = ''
      service_directory="$1"
      if [ ! -p "$service_directory/supervise/ok" ]; then
        exit 1
      fi
      sv -w 1 check "$service_directory" > /dev/null
    '';
  };
  readiness_invocation =
    readiness_retry: dependency_service:
    process.invocation "${readiness_program}/bin/readiness" [
      "${service_path}/${dependency_service.name}"
    ]
    // {
      retry = readiness_retry;
    };
  readiness_probe =
    bus_name_probe: service:
    let
      inherit (service) readiness;
      name_argument = process.argument.text readiness.bus_name;
      name_probe = bus_name_probe // {
        arguments = bus_name_probe.arguments ++ [ name_argument ];
      };
      probes = {
        inherit (readiness) probe;
        bus_name = if bus_name_probe == null then null else name_probe;
      };
    in
    probes.${readiness.variant} or null;
  check_program =
    probe:
    invocation_program.executable {
      name = "check";
      handoff = probe;
    };
  supervision =
    service_settings: logging: dependency_services: bus_name_probe: service:
    let
      readiness_invocations = map (readiness_invocation service_settings.readiness.retry) (
        dependency_services service
      );
      finish_entries = map (farm_entry "finish") (
        finish_files service_settings.restart.delay
      );
      log_connection = logging != null && log_presence service;
      service_invocation =
        if log_connection then
          merged_invocation service.invocation
        else
          service.invocation;
      service_program = invocation_program.executable {
        name = "run";
        invocations =
          cymenixos.linux.absent_pools.presence_invocations {
            inherit (service) name;
            inherit (service) invocation;
            paths = service.paths or [ ];
            service_control = "${runit}/bin/sv";
          }
          ++ readiness_invocations;
        handoff = service_invocation;
      };
      probe = readiness_probe bus_name_probe service;
      check_programs = optional (probe != null) (check_program probe);
      log_program = invocation_program.executable {
        name = "run";
        handoff = recorder_invocation logging service;
      };
      supervision_name = service.name;
      log_supervision_name = "${supervision_name}.log";
      log_entries = [ (farm_entry "log/run" log_program) ];
      check_entries = map (farm_entry "check") check_programs;
      entries = [
        (farm_entry "run" service_program)
      ]
      ++ finish_entries
      ++ check_entries
      ++ optionals log_connection log_entries;
      directory = linkFarm "service-${service.name}" entries;
      log_names = optional log_connection log_supervision_name;
    in
    {
      entry = farm_entry service.name directory;
      names = [ supervision_name ] ++ log_names;
    };
  supervision_invocation =
    supervision_name:
    directory_invocation [
      "--parents"
      (supervision_path supervision_name)
    ];
  power_command = name: argument: {
    name = "bin/${name}";
    path = invocation_program.executable {
      inherit name;
      handoff = process.invocation "${runit}/bin/runit-init" [ argument ];
    };
  };
  power_commands = linkFarm "runit-power-commands" [
    (power_command "halt" "0")
    (power_command "poweroff" "0")
    (power_command "reboot" "6")
  ];
  service_control = writeShellApplication {
    name = "sv";
    text = ''
      export SVDIR="''${SVDIR:-${service_path}}"
      exec ${runit}/bin/sv "$@"
    '';
  };
  publication_program = writeShellApplication {
    name = "service-publication";
    runtimeInputs = [
      coreutils
      runit
    ];
    text = readFile ./services.sh;
  };
  service_supervision = process.invocation "${runit}/bin/runsvdir" [
    "-P"
    service_path
  ];
  stage = name: program: {
    inherit name;
    path = invocation_program.executable ({ inherit name; } // program);
  };
  service_name = service: service.name;
  service_error_path = service: [
    "services"
    service.name
  ];
  readiness_errors =
    bus_name_probe: service:
    let
      readiness_variant = service.readiness.variant;
      readiness_path = service_error_path service ++ [ "readiness" ];
      notification_error = error.mismatch.type {
        path = readiness_path;
        expectation = "a readiness runit realizes, execution, probe or bus_name";
        finding = "notification";
      };
      probe_error = error.mismatch.type {
        path = readiness_path;
        expectation = "a readiness of a bus name beside a probe of bus names";
        finding = "a flavor whose message bus hands the init no probe of bus names";
      };
      probe_absence = readiness_variant == "bus_name" && bus_name_probe == null;
    in
    optional (readiness_variant == "notification") notification_error
    ++ optional probe_absence probe_error;
  key_segment =
    entry_names: segment:
    let
      placeholder = match "[(](.*)[)]" segment;
    in
    if placeholder == null then
      segment
    else
      entry_names.${head placeholder} or null;
  port_offer_presence =
    port: offer:
    let
      segments = filter isString (split "[.]" port.key);
      port_path = map (key_segment offer.entry_names) segments;
      port_length = length port_path;
      adapter_path = port_path ++ [
        "adapters"
        (last offer.path)
      ];
    in
    takeEnd port_length offer.path == port_path
    || takeEnd (port_length + 2) offer.path == adapter_path;
  probe_record = record: {
    inherit (record) path;
    probe = (record.value.probes or { }).bus_name or null;
  };
  probe_presence = record: record.probe != null;
  probe_value = record: record.probe;
  probe_errors =
    probe_records:
    let
      probes = unique (map probe_value probe_records);
      collision = error.collision.offer {
        path = [
          "probes"
          "bus_name"
        ];
        providers = map (record: record.path) probe_records;
      };
    in
    optional (length probes > 1) collision;
in
adapter {
  port = ports.flavors.startup.init;
  name = "runit";
  kernel_interfaces = [ "linux" ];
  dependencies = {
    logging = type.option (type.adapter ports.flavors.base.logging);
    userland = type.adapter ports.flavors.base.userland;
    realizations = {
      services = type.realizations "services" channels.services;
      root = type.realizations "root" channels.root;
      logging = type.realizations "logging" channels.logging;
      userland = type.realizations "userland" channels.userland;
      bootloader = type.realizations "bootloader" channels.bootloader;
      home = type.realizations "home" channels.home;
    };
  };
  implementation =
    {
      node,
      dependencies,
      entries,
      ...
    }:
    let
      log_directories = map record_value dependencies.realizations.logging;
      logging =
        if dependencies.logging == null || log_directories == [ ] then
          null
        else
          {
            inherit (dependencies.logging) recorder;
            inherit (head log_directories) directory;
          };
      offers = dependencies.realizations.services;
      record_value = record: record.value;
      receptions = map record_value offers;
      port_services =
        port:
        let
          port_offers = filter (port_offer_presence port) offers;
        in
        field_values [ "services" ] (map record_value port_offers);
      dependency_services =
        service:
        concatMap port_services (service.dependencies ++ service.awaited_ports);
      dependency_errors =
        service:
        let
          absence = port: port_services port == [ ];
          service_error =
            port:
            error.absence.service {
              path = service_error_path service;
              inherit (port) key;
            };
        in
        map service_error (filter absence service.dependencies);
      name_item = name: { key = name; };
      dependency_items =
        service:
        let
          dependency_names = map service_name (dependency_services service);
        in
        map name_item dependency_names;
      service_table = table service_name identity services;
      successor_items = item: dependency_items service_table.${item.key};
      reached_names =
        service:
        map item_key (genericClosure {
          startSet = dependency_items service;
          operator = successor_items;
        });
      cycle_presence = service: elem service.name (reached_names service);
      cyclic_services = filter cycle_presence services;
      cycle_error = error.cycle {
        paths = map service_error_path cyclic_services;
      };
      cycle_errors = optional (cyclic_services != [ ]) cycle_error;
      logging_presence = logging != null;
      services = field_values [ "services" ] receptions;
      logging_services = filter log_presence services;
      logged_services = optionals logging_presence logging_services;
      stages = linkFarm "runit-stages" [
        (stage "1" { invocations = field_values [ "phases" "start" ] receptions; })
        (stage "2" {
          handoff = service_supervision // {
            environment.PATH = "${runit}/bin";
          };
        })
        (stage "3" {
          invocations =
            field_values [ "phases" "shutdown" ] receptions
            ++ shutdown_invocations node.shutdown.termination;
        })
      ];
      probe_records = filter probe_presence (map probe_record offers);
      bus_name_probe =
        if probe_records == [ ] then null else (head probe_records).probe;
      supervisions = map (supervision node.services logging dependency_services
        bus_name_probe
      ) services;
      supervision_names = concatMap (record: record.names) supervisions;
      supervision_invocations = map supervision_invocation supervision_names;
      service_entries = map (record: record.entry) supervisions;
      service_farm = linkFarm "runit-services" service_entries;
      publication_invocation =
        process.invocation "${publication_program}/bin/service-publication"
          [ "${service_farm}" ];

      log_directory_entry = service: {
        path = log_directory logging service;
      };
      init_root = {
        programs = [
          power_commands
          (hiPrio service_control)
        ];
        configuration_files = [
          {
            path = "/etc/runit";
            source = "${stages}";
          }
        ];
        directories = map log_directory_entry logged_services;
        phases = {
          transition = supervision_invocations;
          completion = [ publication_invocation ];
        };
      };
      init_offer = {
        path = [
          "flavors"
          entries.flavor
          "startup"
          "init"
        ];
        entry_names = entries;
        value = init_root;
      };
      program = "${runit}/bin/runit";
      root = root_composition.root {
        offers = dependencies.realizations.root;
        inherit init_offer;
        bootloader_offers = dependencies.realizations.bootloader;
        home_offers = dependencies.realizations.home;
        userland = (head dependencies.realizations.userland).value;
        init_program = program;
        inherit (entries) flavor;
      };
    in
    {
      interface = {
        inherit program;
        kernel_restart_probe = "${kernel_restart_probe}/bin/kernel-restart-probe";
        generation_entries = root.entries;
      };
      errors =
        root.errors
        ++ concatMap dependency_errors services
        ++ concatMap (readiness_errors bus_name_probe) services
        ++ probe_errors probe_records
        ++ cycle_errors;
    };
}
