{ cymenixos, ... }:
let
  inherit (builtins) elemAt match;
  inherit (cymenixos) filling;
  inherit (cymenixos.linux) firmware_attempt;
  adapter =
    cymenixos.tree.nodes."system/storage/unlocking/endpoint".adapters.dropbear;
  endpoint = cymenixos.tree.ports.system.storage.unlocking.endpoint;
  node_for =
    value:
    filling {
      type = endpoint.settings;
      inherit value;
    };
  outcome =
    store:
    adapter.implementation {
      node = node_for {
        authorized_keys = [ "ssh-ed25519 AAAA owner" ];
        host_key_source = "/var/lib/endpoint/host_key";
        host_key_store = store;
      };
      dependencies = { };
    };
  initramfs = result: (elemAt result.contributions 0).value;
  sealed = initramfs (outcome "trusted_platform_module");
  session_text =
    (elemAt (elemAt sealed.steps.console 1).invocation.arguments 2).text;
  presence = pattern: text: match pattern text != null;
in
[
  {
    name =
      "a start of the firmware that the TPM releases no host key for notes its entry for GRUB"
      + " and restarts once, while a start of GRUB waits for the console";
    outcome = {
      attempt = presence ".*cat /run/firmware_attempt > ${firmware_attempt.file}.*" session_text;
      restart = presence ".*reboot -f.*" session_text;
      grub_start = presence ".*if grep -q \"BOOT_IMAGE=\" /proc/cmdline; then.*" session_text;
    };
    expectation = {
      attempt = true;
      restart = true;
      grub_start = true;
    };
  }
  {
    name =
      "an endpoint that seals its key loads efivarfs on demand,"
      + " one with an early key does not";
    outcome = {
      sealed = sealed.modules;
      early = (initramfs (outcome "early_file")).modules;
    };
    expectation = {
      sealed = {
        start = [ "af_packet" ];
        demand = [ "efivarfs" ];
      };
      early = {
        start = [ "af_packet" ];
        demand = [ ];
      };
    };
  }
]
