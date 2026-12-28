{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    elemAt
    filter
    fromJSON
    head
    map
    match
    readFile
    toJSON
    ;
  inherit (cymenixos) filling process;
  inherit (cymenixos.packages.lib) last;
  init_tree = cymenixos.tree.nodes."flavors/startup/init";
  adapter = init_tree.adapters.runit;
  init_node =
    value:
    filling {
      type = init_tree.port.settings;
      inherit value;
    };
  plain_node = init_node { };
  declared_node = init_node {
    services = {
      restart.delay.milliseconds = 5000;
      readiness.retry = {
        interval.milliseconds = 100;
        time_bound.milliseconds = 15000;
      };
    };
    shutdown.termination.delay.milliseconds = 1500;
  };
  farm_document = entry: {
    inherit (entry) name;
    path = entry.path.text or entry.path;
  };
  farm_text = _: entries: "farm:${toJSON (map farm_document entries)}";
  script_program =
    attributes:
    let
      program = cymenixos.packages.writeShellApplication attributes;
    in
    {
      inherit (program) name text;
      outPath = "script:${program.text}";
    };
  text_packages = cymenixos.packages // {
    linkFarm = farm_text;
    writeShellApplication = script_program;
  };
  root_stub = arguments: {
    entries = arguments.offers ++ [ arguments.init_offer ];
    errors = [ ];
  };
  stub_linux = cymenixos.linux // {
    root_composition.root = root_stub;
  };
  text_linux = stub_linux // {
    invocation_program = cymenixos.linux.invocation_program // {
      executable = toJSON;
    };
  };
  stub_adapter = import ../. {
    cymenixos = cymenixos // {
      linux = stub_linux;
    };
  };
  text_adapter = import ../. {
    cymenixos = cymenixos // {
      packages = text_packages;
      linux = text_linux;
    };
  };
  flavor_entries.flavor = "default";
  init_root =
    result:
    let
      init_offer = last result.interface.generation_entries;
    in
    init_offer.value;
  service = {
    name = "nix_daemon";
    invocation = process.invocation "/bin/daemon" [ ];
    log = null;
    dependencies = [ ];
    awaited_ports = [ ];
    readiness = {
      variant = "execution";
      probe = null;
    };
  };
  logging_service = service // {
    log.name = "nix_daemon";
  };
  logging.recorder = process.invocation "/usr/bin/recorder" [ "-tt" ];
  log_offer = {
    path = [ "logging" ];
    entry_names.flavor = "default";
    value.directory = "/var/log";
  };
  work = services: { inherit services; };
  service_offer = path: value: {
    inherit path value;
    entry_names.flavor = "default";
  };
  provider_offer = service_offer [ "provider" ];
  outcome =
    logging_choice: services:
    stub_adapter.implementation {
      node = plain_node;
      entries = flavor_entries;
      dependencies = {
        logging = logging_choice;
        realizations = {
          services = [ (provider_offer (work services)) ];
          root = [ ];
          logging = [ log_offer ];
        };
      };
    };
  bus_port = cymenixos.tree.nodes."flavors/services/message_bus".port;
  bus_service = service // {
    name = "dbus";
    readiness = {
      variant = "probe";
      probe = process.invocation "/bin/test" [
        "-S"
        "/run/dbus/system_bus_socket"
      ];
    };
  };
  dependent_service = service // {
    name = "rtkit";
    dependencies = [ bus_port ];
  };
  dependent_bus_service = bus_service // {
    dependencies = [ bus_port ];
  };
  bus_outcome = adapter_outcome plain_node stub_adapter;
  bus_offer = {
    path = [
      "flavors"
      "default"
      "services"
      "message_bus"
    ];
    entry_names.flavor = "default";
    value = work [ bus_service ];
  };
  offer_outcome = stub_adapter.implementation {
    node = plain_node;
    entries = flavor_entries;
    dependencies = {
      inherit logging;
      realizations = {
        services = [
          (provider_offer (work [ dependent_service ]))
          bus_offer
        ];
        root = [ ];
        logging = [ log_offer ];
      };
    };
  };
  following_service = service // {
    name = "rtkit";
    awaited_ports = [ bus_port ];
  };
  services_outcome =
    service_offers:
    stub_adapter.implementation {
      node = plain_node;
      entries = flavor_entries;
      dependencies = {
        inherit logging;
        realizations = {
          services = service_offers;
          root = [ ];
          logging = [ log_offer ];
        };
      };
    };
  adapter_outcome =
    node: stated_adapter: bus_services:
    stated_adapter.implementation {
      inherit node;
      entries = flavor_entries;
      dependencies = {
        inherit logging;
        realizations = {
          root = [ ];
          logging = [ log_offer ];
          services = [
            (service_offer [
              "flavors"
              "default"
              "security"
              "realtime_priority"
            ] (work [ dependent_service ]))
            (service_offer [
              "flavors"
              "default"
              "services"
              "message_bus"
            ] (work bus_services))
          ];
        };
      };
    };
  bus_farm =
    node:
    let
      text_outcome = adapter_outcome node text_adapter [ bus_service ];
      publication = elemAt (init_root text_outcome).phases.completion 0;
    in
    (elemAt publication.arguments 0).text;
  farm_entries = text: fromJSON (head (match "farm:(.*)" text));
  farm_names = text: map (entry: entry.name) (farm_entries text);
  farm_path =
    text: name:
    let
      name_presence = entry: entry.name == name;
    in
    (head (filter name_presence (farm_entries text))).path;
  bus_name_probe = process.invocation "/bus/bin/bus-name-presence" [ ];
  login_service = service // {
    name = "elogind";
    readiness = {
      variant = "bus_name";
      probe = null;
      bus_name = "org.freedesktop.login1";
    };
  };
  probe_work = probe: {
    services = [ ];
    probes.bus_name = probe;
  };
  name_outcome =
    probes:
    let
      service_values = [
        (work [ login_service ])
      ]
      ++ map probe_work probes;
    in
    text_adapter.implementation {
      node = plain_node;
      entries = flavor_entries;
      dependencies = {
        inherit logging;
        realizations = {
          services = map provider_offer service_values;
          root = [ ];
          logging = [ log_offer ];
        };
      };
    };
  outcome_farm =
    text_outcome:
    let
      publication = elemAt (init_root text_outcome).phases.completion 0;
    in
    (elemAt publication.arguments 0).text;
  name_check =
    let
      farm = outcome_farm (name_outcome [ bus_name_probe ]);
      check_text = farm_path (farm_path farm "elogind") "check";
    in
    fromJSON check_text;
  service_directory = node: service: farm_path (bus_farm node) service;
  service_file =
    node: service: file:
    farm_path (service_directory node service) file;
  program_document =
    node: service: file:
    fromJSON (service_file node service file);
  readiness_record =
    node:
    let
      document = program_document node "rtkit" "run";
      invocation = elemAt document.invocations 0;
    in
    {
      retry = invocation.retry or null;
      program = baseNameOf invocation.program;
      arguments = map argument_text invocation.arguments;
    };
  finish_text =
    node: head (match "script:(.*)/bin/finish" (service_file node "dbus" "finish"));
  finish_pattern =
    seconds: ".*RESTART_DELAY='?${seconds}'?\n.*exec sleep \"\\$RESTART_DELAY\"\n+";
  stage_document =
    node:
    let
      configuration = elemAt (text_root node [ ]).configuration_files 0;
      stages = configuration.source;
    in
    fromJSON (farm_path stages "3");
  termination_text =
    node:
    let
      invocation = head (stage_document node).invocations;
    in
    (elemAt invocation.arguments 2).text;
  text_root =
    node: services:
    init_root (
      text_adapter.implementation {
        inherit node;
        entries = flavor_entries;
        dependencies = {
          inherit logging;
          realizations = {
            services = [ (provider_offer (work services)) ];
            root = [ ];
            logging = [ log_offer ];
          };
        };
      }
    );
  readiness_errors =
    readiness:
    let
      unready_service = service // {
        inherit readiness;
      };
    in
    map cymenixos.error.description (outcome logging [ unready_service ]).errors;
  flavor_root = services: init_root (outcome logging services);
  argument_text = argument: argument.text;
  invocation_description = invocation: {
    program = baseNameOf invocation.program;
    arguments = map argument_text invocation.arguments;
  };
  supervision_descriptions =
    services: map invocation_description (flavor_root services).phases.transition;
  second_service = service // {
    invocation = process.invocation "/bin/second_daemon" [ ];
  };
  error_variants = result: map (entry: entry.variant) result.errors;
  farm_pattern = "/nix/store/[a-z0-9]+-(runit-services)";
  farm_name =
    text:
    let
      farm_match = match farm_pattern text;
    in
    if farm_match == null then text else elemAt farm_match 0;
  publication_record =
    root_value:
    let
      record = invocation_description (elemAt root_value.phases.completion 0);
    in
    record // { arguments = map farm_name record.arguments; };
  publication_script = readFile ../services.sh;
  script_presence = text: match ".*${text}.*" publication_script != null;
in
[
  {
    name = "runit hands the program runit on as the interface";
    outcome =
      match "/nix/store/[a-z0-9]+-runit-[0-9.]+/bin/runit"
        (outcome logging [ ]).interface.program;
    expectation = [ ];
  }
  {
    name =
      "runit offers a probe of the start of a loaded kernel in its stage 3 as its kernel"
      + " restart";
    outcome =
      cymenixos.packages.lib.hasInfix "grep --quiet kexec_loaded /etc/runit/3"
        (text_adapter.implementation {
          node = plain_node;
          entries = flavor_entries;
          dependencies = {
            inherit logging;
            realizations = {
              services = [ (provider_offer (work [ ])) ];
              root = [ ];
              logging = [ log_offer ];
            };
          };
        }).interface.kernel_restart_probe;
    expectation = true;
  }
  {
    name =
      "runit offers no channel and reads the channels bootloader, home, logging, root, services"
      + " and userland";
    outcome = {
      inherit (adapter) realizations kernel_interfaces;
      channels = attrNames adapter.dependencies.realizations;
    };
    expectation = {
      realizations = [ ];
      kernel_interfaces = [ "linux" ];
      channels = [
        "bootloader"
        "home"
        "logging"
        "root"
        "services"
        "userland"
      ];
    };
  }
  {
    name =
      "runit composes the root of its flavor from every offer of the channel root and its own"
      + " work last";
    outcome =
      let
        root_value.programs = [ ];
        provider_root = {
          path = [ "provider" ];
          entry_names = flavor_entries;
          value = root_value;
        };
        result = stub_adapter.implementation {
          node = plain_node;
          entries = flavor_entries;
          dependencies = {
            inherit logging;
            realizations = {
              services = [ (provider_offer (work [ ])) ];
              root = [ provider_root ];
              logging = [ log_offer ];
            };
          };
        };
      in
      map (offer: offer.path) result.interface.generation_entries;
    expectation = [
      [ "provider" ]
      [
        "flavors"
        "default"
        "startup"
        "init"
      ]
    ];
  }
  {
    name =
      "runit declares the logging, the userland and the channels of its flavor beside the"
      + " dependencies of the init";
    outcome = attrNames adapter.dependencies;
    expectation = attrNames adapter.port.dependencies ++ [
      "logging"
      "realizations"
      "userland"
    ];
  }
  {
    name =
      "runit brings the commands that halt, power off and reboot, and the command that controls"
      + " a service";
    outcome = map (program: program.name) (flavor_root [ ]).programs;
    expectation = [
      "runit-power-commands"
      "sv"
    ];
  }
  {
    name = "runit writes its stages at the etc of the flavor";
    outcome = map (file: file.path) (flavor_root [ ]).configuration_files;
    expectation = [ "/etc/runit" ];
  }
  {
    name = "runit manages no link of a service";
    outcome = (flavor_root [ service ]).links or [ ];
    expectation = [ ];
  }
  {
    name = "runit publishes the services of the generation once it is complete";
    outcome = publication_record (flavor_root [ service ]);
    expectation = {
      program = "service-publication";
      arguments = [ "runit-services" ];
    };
  }
  {
    name =
      "the publication restarts a service only when its programs change beside their"
      + " interpreter";
    outcome = map script_presence [
      "tail --lines \\+2"
      "sv -w 30 force-restart"
      "mv --exchange"
    ];
    expectation = [
      true
      true
      true
    ];
  }
  {
    name = "runit prepares the supervision of every service";
    outcome = supervision_descriptions [ service ];
    expectation = [
      {
        program = "mkdir";
        arguments = [
          "--parents"
          "/run/runit/supervise.nix_daemon"
        ];
      }
    ];
  }
  {
    name = "a service retains its supervision when its programs change";
    outcome =
      supervision_descriptions [ service ]
      == supervision_descriptions [ second_service ];
    expectation = true;
  }
  {
    name = "a service that states no log retains no directory of a log";
    outcome = (flavor_root [ service ]).directories;
    expectation = [ ];
  }
  {
    name = "runit retains the log of a service below the directory of the logs";
    outcome = (flavor_root [ logging_service ]).directories;
    expectation = [ { path = "/var/log/nix_daemon"; } ];
  }
  {
    name = "runit prepares the supervision of the log of a service as well";
    outcome = supervision_descriptions [ logging_service ];
    expectation = [
      {
        program = "mkdir";
        arguments = [
          "--parents"
          "/run/runit/supervise.nix_daemon"
        ];
      }
      {
        program = "mkdir";
        arguments = [
          "--parents"
          "/run/runit/supervise.nix_daemon.log"
        ];
      }
    ];
  }
  {
    name = "a flavor without a logging runs a service that states no log";
    outcome = error_variants (outcome null [ service ]);
    expectation = [ ];
  }
  {
    name = "a service that states a log in a flavor without a logging runs unlogged";
    outcome = error_variants (outcome null [ logging_service ]);
    expectation = [ ];
  }
  {
    name = "a service waits ten seconds at most for every service of the port it depends on";
    outcome =
      let
        document = program_document plain_node "rtkit" "run";
        invocation = elemAt document.invocations 0;
        script = head (match "script:(.*)/bin/readiness" invocation.program);
        presence = text: cymenixos.packages.lib.hasInfix text script;
      in
      readiness_record plain_node
      // {
        waits_for_supervision =
          presence "-p \"$service_directory/supervise/ok\"" && presence "sv -w 1 check";
      };
    expectation = {
      retry = {
        interval.milliseconds = 100;
        time_bound.milliseconds = 10000;
      };
      program = "readiness";
      arguments = [ "/run/runit/service/dbus" ];
      waits_for_supervision = true;
    };
  }
  {
    name = "a declared retry of the readiness reaches the invocation of every dependency";
    outcome = (readiness_record declared_node).retry;
    expectation = {
      interval.milliseconds = 100;
      time_bound.milliseconds = 15000;
    };
  }
  {
    name = "a service restarts at the pace of runsv where no restart delay is declared";
    outcome = farm_names (service_directory plain_node "dbus");
    expectation = [
      "run"
      "check"
    ];
  }
  {
    name = "a service that exits with an error restarts after the declared delay";
    outcome = match (finish_pattern "5") (finish_text declared_node);
    expectation = [ ];
  }
  {
    name = "a delay of the restart retains its milliseconds";
    outcome = match (finish_pattern "0.250") (
      finish_text (init_node {
        services.restart.delay.milliseconds = 250;
      })
    );
    expectation = [ ];
  }
  {
    name = "the shutdown ends every remaining process two seconds after the signal TERM";
    outcome = match ".*sleep 2\n.*" (termination_text plain_node);
    expectation = [ ];
  }
  {
    name = "a declared delay of the termination reaches the shutdown";
    outcome = match ".*sleep 1.500\n.*" (termination_text declared_node);
    expectation = [ ];
  }
  {
    name = "a restart delay that is a bare integer is no duration";
    outcome = map (entry: entry.variant) (
      cymenixos.type.errors {
        type = init_tree.port.settings;
        value.services.restart.delay = 5;
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a service whose readiness is a probe checks with its probe";
    outcome = (program_document plain_node "dbus" "check").handoff.program;
    expectation = "/bin/test";
  }
  {
    name = "a realization of the channel services fills the port a service depends on";
    outcome = offer_outcome.errors;
    expectation = [ ];
  }
  {
    name = "a service whose awaited port offers no services starts without an error";
    outcome =
      (services_outcome [ (provider_offer (work [ following_service ])) ]).errors;
    expectation = [ ];
  }
  {
    name = "a service waits for the services of its awaited port as for a dependency";
    outcome = init_root (services_outcome [
      (provider_offer (work [ following_service ]))
      bus_offer
    ]);
    expectation = init_root offer_outcome;
  }
  {
    name = "a service that depends on a port without services is an error";
    outcome = map cymenixos.error.description (bus_outcome [ ]).errors;
    expectation = [
      (
        "services.rtkit: depends on services of port "
        + "flavors.(flavor).services.message_bus, none stated"
      )
    ];
  }
  {
    name = "runit cannot realize the readiness of a notification";
    outcome = readiness_errors {
      variant = "notification";
      probe = null;
    };
    expectation = [
      (
        "services.nix_daemon.readiness: expected a readiness runit realizes, "
        + "execution, probe or bus_name, found notification"
      )
    ];
  }
  {
    name = "a service whose readiness is a bus name checks with the probe of bus names";
    outcome = {
      inherit (name_check.handoff) program;
      arguments = map argument_text name_check.handoff.arguments;
    };
    expectation = {
      program = "/bus/bin/bus-name-presence";
      arguments = [ "org.freedesktop.login1" ];
    };
  }
  {
    name = "a readiness of a bus name without a probe of bus names is an error";
    outcome = map cymenixos.error.description (name_outcome [ ]).errors;
    expectation = [
      (
        "services.elogind.readiness: expected a readiness of a bus name beside a "
        + "probe of bus names, found a flavor whose message bus hands the init no "
        + "probe of bus names"
      )
    ];
  }
  {
    name = "two different probes of bus names collide";
    outcome = error_variants (name_outcome [
      bus_name_probe
      (process.invocation "/other/bin/bus-name-presence" [ ])
    ]);
    expectation = [ "offer_collision" ];
  }
  {
    name = "runit realizes the readiness of a probe";
    outcome = readiness_errors bus_service.readiness;
    expectation = [ ];
  }
  {
    name = "a service that depends on the port of its own services is a cycle";
    outcome =
      map cymenixos.error.description
        (bus_outcome [ dependent_bus_service ]).errors;
    expectation = [
      "services.dbus: cycle of dependencies"
    ];
  }
  {
    name = "services that wait for each other are a cycle";
    outcome =
      let
        realtime_port = cymenixos.tree.nodes."flavors/security/realtime_priority".port;
        waiting_bus_service = bus_service // {
          dependencies = [ realtime_port ];
        };
      in
      map cymenixos.error.description (bus_outcome [ waiting_bus_service ]).errors;
    expectation = [
      "services.rtkit -> services.dbus: cycle of dependencies"
    ];
  }
]
