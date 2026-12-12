{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    elemAt
    filter
    head
    match
    ;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/hardware/processor/frequency_scaling";
  inherit (node.adapters) auto_cpufreq;
  settings = filling {
    type = auto_cpufreq.settings;
    value = { };
  };
  outcome = auto_cpufreq.implementation {
    node = { };
    inherit settings;
    contributions = [ ];
    dependencies = { };
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  receiver_key = contribution: contribution.receiver.key;
  receiver_match = key: contribution: receiver_key contribution == key;
  port_key = key: "flavors.(flavor).${key}";
  received_value =
    key:
    let
      matches = filter (receiver_match (port_key key)) outcome.contributions;
    in
    (head matches).value;
  store_parts =
    path: match "/nix/store/[a-z0-9]+-(.*)-[0-9][^/-]*(/.*)?" "${path}";
  package_file = path: elemAt (store_parts path) 1;
  package_root = path: head (match "(/nix/store/[a-z0-9]+-[^/]+).*" "${path}");
  argument_text = argument: argument.text;
  service = head (received_value "startup.init").services;
  bin_pattern = package: "/nix/store/[a-z0-9]+-${package}-[^/]+/bin";
  path_pattern = concatStringsSep ":" (
    map bin_pattern [
      "bash-interactive"
      "coreutils"
      "gnugrep"
      "kmod"
    ]
  );
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = auto_cpufreq.settings;
        inherit value;
      }
    );
in
[
  {
    name = "auto_cpufreq contributes to the init and the hierarchy";
    outcome = map receiver_key outcome.contributions;
    expectation = [
      "flavors.(flavor).startup.init"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "auto_cpufreq runs as the service auto_cpufreq in its daemon mode";
    outcome = {
      inherit (service) name;
      arguments = map argument_text service.invocation.arguments;
    };
    expectation = {
      name = "auto_cpufreq";
      arguments = [ "--daemon" ];
    };
  }
  {
    name = "the daemon of auto_cpufreq is a binary of the program it installs";
    outcome = {
      same_package =
        package_root service.invocation.program
        == package_root (head (received_value "base.hierarchy").programs);
      file = package_file service.invocation.program;
    };
    expectation = {
      same_package = true;
      file = "/bin/auto-cpufreq";
    };
  }
  {
    name = "the daemon of auto_cpufreq finds bash, the core utilities, grep and lsmod";
    outcome = match path_pattern service.invocation.environment.PATH != null;
    expectation = true;
  }
  {
    name = "a setting that auto_cpufreq does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
  {
    name = "auto_cpufreq writes no configuration by default";
    outcome = (received_value "base.hierarchy").configuration_files;
    expectation = [ ];
  }
  {
    name = "a power source with a governor and a turbo writes the configuration";
    outcome =
      let
        declared = auto_cpufreq.implementation {
          node = { };
          settings = filling {
            type = auto_cpufreq.settings;
            value.power_sources.battery = {
              governor = "powersave";
              turbo = "omission";
            };
          };
          contributions = [ ];
          dependencies = { };
          collection = { };
          entries = { };
          manifest = { };
          context = { };
        };
        hierarchy = (elemAt declared.contributions 1).value;
      in
      map (file: file.path) hierarchy.configuration_files;
    expectation = [ "/etc/auto-cpufreq.conf" ];
  }
  {
    name = "a turbo that auto_cpufreq guesses is no mode";
    outcome = setting_variants { power_sources.charger.turbo = "guess"; };
    expectation = [ "type_mismatch" ];
  }
]
