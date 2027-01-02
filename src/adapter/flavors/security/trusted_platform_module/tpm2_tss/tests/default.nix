{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    filter
    fromJSON
    head
    match
    parseDrvName
    readFile
    ;
  inherit (cymenixos) type;
  module_node = cymenixos.tree.nodes."flavors/security/trusted_platform_module";
  tpm2_tss = module_node.adapters.tpm2_tss;
  yielded = tpm2_tss.implementation {
    node = { };
    settings = { };
  };
  root_work = head yielded.interface.realization.root;
  inherit (root_work) configuration_files;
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
  inherit (yielded.interface) unsealing;
  unsealing_text = readFile unsealing.program;
  content_name =
    content:
    let
      name = baseNameOf content;
      store_match = match "[a-z0-9]{32}-(.*)" name;
    in
    if store_match == null then name else head store_match;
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
    outcome = tpm2_tss.realizations;
    expectation = [ "root" ];
  }
  {
    name = "tpm2_tss offers its realization in the channel root alone";
    outcome = attrNames yielded.interface.realization;
    expectation = [ "root" ];
  }
  {
    name = "tpm2_tss gives the machine no group, a grant reaches the module";
    outcome = root_work ? groups;
    expectation = false;
  }
  {
    name = "the tools of the module are programs of the generation";
    outcome = map package_name root_work.programs;
    expectation = [
      "tpm2-tss"
      "tpm2-tools"
      "tpm2-pkcs11"
      "tpm2-pkcs11"
    ];
  }
  {
    name = "the root receives the outputs out and bin of tpm2-pkcs11";
    outcome = map output_name root_work.programs;
    expectation = [
      "out"
      "out"
      "out"
      "bin"
    ];
  }
  {
    name = "every session names the resource manager to the tools";
    outcome = map variable_name root_work.session_variables;
    expectation = [
      "TPM2TOOLS_TCTI"
      "TPM2_PKCS11_TCTI"
    ];
  }
  {
    name = "the tools reach the module through the resource manager";
    outcome = map variable_value root_work.session_variables;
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
    name = "the feature API retains its state at the paths of the root";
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
    outcome = root_work.directories;
    expectation = [
      { path = "/var/lib/tpm2-tss/system/keystore"; }
      { path = "/run/tpm2-tss/eventlog"; }
    ];
  }
  {
    name = "tpm2_tss offers the sealing and the verification of its parts";
    outcome = map baseNameOf [
      yielded.interface.sealing.program
      yielded.interface.sealing.verification
    ];
    expectation = [
      "measurement-sealing"
      "measurement-verification"
    ];
  }
  {
    name =
      "the unsealing of tpm2_tss brings its program, tpm2 under the name tpm2, which its"
      + " multi-call program needs to read a subcommand, and the device transmission into the"
      + " initramfs and loads efivarfs on demand";
    outcome = {
      program = yielded.interface.unsealing.program == head unsealing.contents;
      contents = map content_name unsealing.contents;
      inherit (unsealing) modules;
    };
    expectation = {
      program = true;
      contents = [
        "measurement-unsealing"
        "tpm2-command"
        "libtss2-tcti-device.so.0"
      ];
      modules = [ "efivarfs" ];
    };
  }
  {
    name =
      "the unsealing of tpm2_tss reads the number of the started entry from the variable"
      + " BootCurrent of the vendor the specification of UEFI defines";
    outcome = match ".*tail -c 2 ([^\n]*)\n.*" unsealing_text;
    expectation = [
      "/sys/firmware/efi/efivars/BootCurrent-8be4df61-93ca-11d2-aa0d-00e098032b8c"
    ];
  }
  {
    name = "tpm2_tss adds no phase to the activation";
    outcome = root_work ? phases;
    expectation = false;
  }
]
