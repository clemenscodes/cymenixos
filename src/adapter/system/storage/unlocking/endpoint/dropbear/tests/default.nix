{ cymenixos, ... }:
let
  inherit (builtins)
    elemAt
    filter
    head
    match
    readFile
    ;
  inherit (cymenixos) filling;
  adapter =
    cymenixos.tree.nodes."system/storage/unlocking/endpoint".adapters.dropbear;
  endpoint = cymenixos.tree.ports.system.storage.unlocking.endpoint;
  module_node = cymenixos.tree.nodes."flavors/security/trusted_platform_module";
  module_interface =
    (module_node.adapters.tpm2_tss.implementation {
      node = { };
      settings = { };
    }).interface;
  shells.desktop.authorized_keys = {
    clemens = [ "ssh-ed25519 AAAA owner" ];
    guest = [ "ssh-ed25519 BBBB guest" ];
  };
  node_for =
    value:
    filling {
      type = endpoint.settings;
      inherit value;
    };
  outcome_for =
    trusted_platform_modules: store:
    adapter.implementation {
      node = node_for {
        host_key_source = "/var/lib/endpoint/host_key";
        host_key_store = store;
      };
      settings.sealing_index = 20709376;
      dependencies = {
        inherit shells;
        connections = { };
        inherit trusted_platform_modules;
        unlocking.pipe = "/run/cymenixos/unlocking";
      };
    };
  outcome = outcome_for { desktop = module_interface; };
  outcome_account =
    account:
    adapter.implementation {
      node = node_for {
        inherit account;
        host_key_source = "/var/lib/endpoint/host_key";
      };
      settings.sealing_index = 20709376;
      dependencies = {
        inherit shells;
        connections = { };
        trusted_platform_modules = { };
        unlocking.pipe = "/run/cymenixos/unlocking";
      };
    };
  key_file = file: file.path == "/root/.ssh/authorized_keys";
  endpoint_keys =
    implementation: account:
    readFile (head (
      filter key_file (head (implementation account).interface.realization.early)
      .files
    )).source;
  initramfs = result: head result.interface.realization.early;
  sealed_settings = initramfs (outcome "trusted_platform_module");
  session_text =
    let
      endpoint_work = head sealed_settings.phases.block_device;
    in
    (elemAt (elemAt endpoint_work.invocations 1).arguments 2).text;
  network_text =
    let
      endpoint_work = head sealed_settings.phases.block_device;
    in
    (elemAt (elemAt endpoint_work.invocations 0).arguments 2).text;
  end_text = (elemAt (head sealed_settings.phases.completion).arguments 2).text;
  unsealing_call = match ".*if ! ([^ ]+) 20709376 [^ ]+; then.*" session_text;
  presence = pattern: text: match pattern text != null;
  error_variant = error: error.variant;
in
[
  {
    name = "an endpoint whose unlocking states no pipe is an error";
    outcome =
      map (stated_error: stated_error.variant)
        (adapter.implementation {
          node = node_for {
            host_key_source = "/var/lib/endpoint/host_key";
            host_key_store = "trusted_platform_module";
          };
          settings.sealing_index = 20709376;
          dependencies = {
            inherit shells;
            trusted_platform_modules.desktop = module_interface;
            unlocking.pipe = null;
          };
        }).errors;
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an endpoint of dropbear offers four channels of linux";
    outcome = {
      inherit (adapter) realizations kernel_interfaces;
    };
    expectation = {
      realizations = [
        "early"
        "root"
        "boot"
        "probes"
      ];
      kernel_interfaces = [ "linux" ];
    };
  }
  {
    name =
      "an endpoint that seals its key reads it through the unsealing of the trusted"
      + " platform module and starts no endpoint where it releases nothing";
    outcome = {
      unsealing = unsealing_call == [ module_interface.unsealing.program ];
      ending_presence = presence ".*no endpoint.*exit 0.*" session_text;
    };
    expectation = {
      unsealing = true;
      ending_presence = true;
    };
  }
  {
    name =
      "an endpoint that seals its key takes the modules and the contents of the unsealing,"
      + " one with an early key does not";
    outcome = {
      sealed_settings = {
        inherit (sealed_settings) modules;
        unsealing_contents =
          map (content: elemAt sealed_settings.contents (content + 3))
            [
              0
              1
              2
            ];
      };
      early = (initramfs (outcome "early_file")).modules;
    };
    expectation = {
      sealed_settings = {
        modules = {
          start = [ "af_packet" ];
          demand = module_interface.unsealing.modules;
        };
        unsealing_contents = module_interface.unsealing.contents;
      };
      early = {
        start = [ "af_packet" ];
        demand = [ ];
      };
    };
  }
  {
    name =
      "an endpoint that seals its key hands the bootloader its own sealing and the"
      + " verification of the trusted platform module";
    outcome =
      map
        (measured: {
          sealing = baseNameOf measured.sealing;
          inherit (measured) verification;
        })
        (head (outcome "trusted_platform_module").interface.realization.boot)
        .measured_programs;
    expectation = [
      {
        sealing = "endpoint-sealing";
        inherit (module_interface.sealing) verification;
      }
    ];
  }
  {
    name =
      "an endpoint goes on asking for a lease in the background until a server answers, and"
      + " its end stops that asking";
    outcome = {
      background = presence ".*udhcpc -i \"[$]name\" -b -q -t 5 [^\n]* [&]\n.*" network_text;
      surrender = presence ".*no lease.*" network_text;
      stop = presence ".*killall udhcpc.*" end_text;
    };
    expectation = {
      background = true;
      surrender = false;
      stop = true;
    };
  }
  {
    name = "an endpoint that seals its key without a trusted platform module is an error";
    outcome = map error_variant (outcome_for { } "trusted_platform_module").errors;
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an endpoint without an account admits the keys of every account of every remote shell";
    outcome = endpoint_keys outcome_account null;
    expectation = "ssh-ed25519 AAAA owner\nssh-ed25519 BBBB guest\n";
  }
  {
    name = "an endpoint with an account admits only the keys the remote shells authorize for it";
    outcome = endpoint_keys outcome_account "clemens";
    expectation = "ssh-ed25519 AAAA owner\n";
  }
  {
    name = "an endpoint that no remote shell authorizes a key for is an error at its account";
    outcome = map error_variant (outcome_account "root").errors;
    expectation = [ "type_mismatch" ];
  }
]
