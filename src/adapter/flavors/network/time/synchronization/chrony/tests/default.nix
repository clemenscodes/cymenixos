{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    filter
    head
    isString
    match
    split
    ;
  text_packages = cymenixos.packages // {
    writeText = _: text: text;
  };
  chrony = import ../. {
    cymenixos = cymenixos // {
      packages = text_packages;
    };
  };
  synchronization = import ../../. { inherit cymenixos; };
  settings_outcome =
    node_settings:
    chrony.implementation {
      node = cymenixos.filling {
        type = synchronization.settings;
        value = node_settings;
      };
      settings = { };
      dependencies = { };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  record_offers =
    node_settings:
    let
      inherit ((settings_outcome node_settings).interface) realization;
      invocation_name = invocation: baseNameOf invocation.program;
    in
    {
      services = map (service: service.name) (head realization.services).services;
      release_programs = map invocation_name (head realization.root).phases.release;
      persisted_paths =
        map (directory: directory.path)
          (head realization.persistence).directories;
    };
  configuration_lines =
    node_settings:
    let
      outcome = settings_outcome node_settings;
      outcome_root_work = head outcome.interface.realization.root;
      inherit (head outcome_root_work.configuration_files) source;
    in
    filter isString (split "\n" source);
  client_implementation = chrony.implementation {
    node = cymenixos.filling {
      type = synchronization.settings;
      value.clients.networks = [
        "192.168.178.0/24"
        "fd00::/8"
      ];
    };
    settings = { };
    dependencies = { };
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  client_realization = client_implementation.interface.realization;
  client_firewall = head client_realization.firewall;
  client_root_work = head client_realization.root;
  client_source = (head client_root_work.configuration_files).source;
  client_line = line: isString line && match "allow .*" line != null;
  implementation = chrony.implementation {
    node = {
      servers = [
        {
          name = "time.example.org";
          kind = "pool";
          burst = true;
          authentication = null;
        }
      ];
      clock_correction = {
        threshold.milliseconds = 1000;
        limit = 3;
      };
      hardware_clock.synchronization = true;
      clients.networks = [ ];
    };
    settings = { };
    dependencies = { };
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  inherit (implementation.interface) realization;
  offer_presence = channel: realization.${channel} != [ ];
  root_work = head realization.root;
  service = head (head realization.services).services;
  state_invocation = head root_work.phases.transition;
  argument_text = argument: argument.text;
  configuration_source = (head root_work.configuration_files).source;
  source_line = line: isString line && match "pool .*" line != null;
  source_lines = filter source_line (split "\n" configuration_source);
in
[
  {
    name = "a chrony offers its realization in drivers, persistence, services and root";
    outcome = filter offer_presence (attrNames realization);
    expectation = [
      "drivers"
      "persistence"
      "root"
      "services"
    ];
  }
  {
    name = "a chrony runs as the service chrony of the account chrony";
    outcome = {
      inherit (service) name;
      program = baseNameOf service.invocation.program;
      arguments = map argument_text service.invocation.arguments;
    };
    expectation = {
      name = "chrony";
      program = "chronyd";
      arguments = [
        "-d"
        "-u"
        "chrony"
        "-f"
        "/etc/chrony.conf"
      ];
    };
  }
  {
    name = "a chrony installs its configuration file and its account";
    outcome = {
      files = map (file: file.path) root_work.configuration_files;
      accounts = root_work.service_accounts;
    };
    expectation = {
      files = [ "/etc/chrony.conf" ];
      accounts = [
        {
          name = "chrony";
          home = "/var/lib/chrony";
        }
      ];
    };
  }
  {
    name = "a chrony records the time and restores it as the last step of a start";
    outcome = record_offers { };
    expectation = {
      services = [
        "chrony"
        "clock_record"
      ];
      release_programs = [ "clock-restoration" ];
      persisted_paths = [
        "/var/lib/chrony"
        "/var/lib/clock"
      ];
    };
  }
  {
    name = "the driver of the hardware clock loads before the last step of a start";
    outcome = (head realization.drivers).modules.start;
    expectation = [ "rtc_cmos" ];
  }
  {
    name = "a chrony without a clock correction never restores the clock";
    outcome = record_offers { clock_correction = null; };
    expectation = {
      services = [ "chrony" ];
      release_programs = [ ];
      persisted_paths = [ "/var/lib/chrony" ];
    };
  }
  {
    name = "a chrony creates the directories of its state in the transition";
    outcome = map argument_text state_invocation.arguments;
    expectation = [
      "--directory"
      "--owner=chrony"
      "--group=chrony"
      "--mode=0750"
      "/var/lib/chrony"
      "/run/chrony"
    ];
  }
  {
    name = "a chrony queries every server as a pool";
    outcome = source_lines;
    expectation = [ "pool time.example.org iburst" ];
  }
  {
    name = "a chrony steps the clock and retains the clock of the hardware in line by default";
    outcome = configuration_lines { };
    expectation = [
      "pool pool.ntp.org iburst"
      "driftfile /var/lib/chrony/drift"
      "ntsdumpdir /var/lib/chrony"
      "makestep 1 3"
      "rtcsync"
      ""
    ];
  }
  {
    name = "declared servers, clock correction and clock of the hardware reach the configuration";
    outcome = configuration_lines {
      servers = [
        {
          name = "time.cloudflare.com";
          kind = "server";
          authentication = "network_time_security";
        }
        {
          name = "ptbtime1.ptb.de";
          burst = false;
        }
      ];
      clock_correction = {
        threshold.milliseconds = 500;
        limit = -1;
      };
      hardware_clock.synchronization = false;
    };
    expectation = [
      "server time.cloudflare.com iburst nts"
      "pool ptbtime1.ptb.de"
      "driftfile /var/lib/chrony/drift"
      "ntsdumpdir /var/lib/chrony"
      "makestep 0.5 -1"
      ""
    ];
  }
  {
    name = "a chrony serves no clients by default";
    outcome = filter client_line (split "\n" configuration_source);
    expectation = [ ];
  }
  {
    name = "declared networks of clients reach the configuration and open the port of NTP to them";
    outcome = {
      lines = filter client_line (split "\n" client_source);
      inherit (client_firewall) openings;
    };
    expectation = {
      lines = [
        "allow 192.168.178.0/24"
        "allow fd00::/8"
      ];
      openings = [
        {
          protocol = "user_datagram_protocol";
          port = 123;
          sources = [
            "192.168.178.0/24"
            "fd00::/8"
          ];
        }
      ];
    };
  }
  {
    name = "a chrony without a clock correction only slews the clock";
    outcome = configuration_lines { clock_correction = null; };
    expectation = [
      "pool pool.ntp.org iburst"
      "driftfile /var/lib/chrony/drift"
      "ntsdumpdir /var/lib/chrony"
      "rtcsync"
      ""
    ];
  }
]
