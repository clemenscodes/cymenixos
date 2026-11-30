{ core, platform }:
let
  inherit (builtins)
    filter
    fromJSON
    head
    match
    parseDrvName
    readFile
    ;
  inherit (core.module_system) type;
  module_node = platform.tree.nodes."flavors/security/trusted_platform_module";
  tpm2_tss = module_node.adapters.tpm2_tss;
  yielded = tpm2_tss.implementation {
    node = { };
    settings = { };
    contributions = [ ];
  };
  receiver_key = contribution: contribution.receiver.key;
  receiving = key: contribution: receiver_key contribution == key;
  value_for =
    key:
    let
      received = filter (receiving key) yielded.contributions;
    in
    (head received).value;
  hierarchy = value_for "flavors.(flavor).base.hierarchy";
  inherit (hierarchy) configuration_files;
  store_pattern = "/nix/store/[a-z0-9]{32}";
  store_name = text: head (match "${store_pattern}-(.*)" text);
  package_name = program: (parseDrvName (store_name "${program}")).name;
  output_name = program: program.outputName;
  file_path = file: file.path;
  stated_file = path: file: file.path == path;
  source_for =
    path:
    let
      stated = filter (stated_file path) configuration_files;
    in
    (head stated).source;
  feature_configuration = fromJSON (
    readFile (source_for "/etc/tpm2-tss/fapi-config.json")
  );
  profile_directory = "etc/tpm2-tss/fapi-profiles";
  profile_pattern = "${store_pattern}-tpm2-tss-[0-9.]+/${profile_directory}";
  variable_name = variable: variable.name;
  variable_value = variable: variable.value;
  port_key = port: port.key;
in
[
  {
    name = "tpm2_tss declares no settings of its own";
    outcome = tpm2_tss.settings.fields;
    expectation = { };
  }
  {
    name = "an empty value conforms to the settings of tpm2_tss";
    outcome = type.errors {
      type = tpm2_tss.settings;
      value = { };
    };
    expectation = [ ];
  }
  {
    name = "tpm2_tss hands the device manager no rule of its own";
    outcome = map port_key tpm2_tss.receivers;
    expectation = [ "flavors.(flavor).base.hierarchy" ];
  }
  {
    name = "tpm2_tss contributes to the hierarchy alone";
    outcome = map receiver_key yielded.contributions;
    expectation = [ "flavors.(flavor).base.hierarchy" ];
  }
  {
    name = "tpm2_tss gives the machine no group, a grant reaches the module";
    outcome = hierarchy ? groups;
    expectation = false;
  }
  {
    name = "the tools of the module are programs of the generation";
    outcome = map package_name hierarchy.programs;
    expectation = [
      "tpm2-tss"
      "tpm2-tools"
      "tpm2-pkcs11"
      "tpm2-pkcs11"
    ];
  }
  {
    name = "the hierarchy receives the outputs out and bin of tpm2-pkcs11";
    outcome = map output_name hierarchy.programs;
    expectation = [
      "out"
      "out"
      "out"
      "bin"
    ];
  }
  {
    name = "every session names the resource manager to the tools";
    outcome = map variable_name hierarchy.session_variables;
    expectation = [
      "TPM2TOOLS_TCTI"
      "TPM2_PKCS11_TCTI"
    ];
  }
  {
    name = "the tools reach the module through the resource manager";
    outcome = map variable_value hierarchy.session_variables;
    expectation = [
      "device:/dev/tpmrm0"
      "device:/dev/tpmrm0"
    ];
  }
  {
    name = "the feature API reads its configuration and its profiles in /etc";
    outcome = map file_path configuration_files;
    expectation = [
      "/etc/tpm2-tss/fapi-config.json"
      "/etc/tpm2-tss/fapi-profiles"
    ];
  }
  {
    name = "the profiles of the feature API come from the package tpm2-tss";
    outcome =
      match profile_pattern (source_for "/etc/tpm2-tss/fapi-profiles") != null;
    expectation = true;
  }
  {
    name = "the feature API reaches the module through the resource manager";
    outcome = feature_configuration.tcti;
    expectation = "device:/dev/tpmrm0";
  }
  {
    name = "the feature API keeps its state at the paths of the hierarchy";
    outcome = {
      inherit (feature_configuration)
        profile_dir
        system_dir
        log_dir
        ;
    };
    expectation = {
      profile_dir = "/etc/tpm2-tss/fapi-profiles/";
      system_dir = "/var/lib/tpm2-tss/system/keystore";
      log_dir = "/run/tpm2-tss/eventlog/";
    };
  }
  {
    name = "the key store and the event log of the system belong to root";
    outcome = hierarchy.directories;
    expectation = [
      { path = "/var/lib/tpm2-tss/system/keystore"; }
      { path = "/run/tpm2-tss/eventlog"; }
    ];
  }
  {
    name = "tpm2_tss adds no step to the activation";
    outcome = hierarchy ? steps;
    expectation = false;
  }
]
