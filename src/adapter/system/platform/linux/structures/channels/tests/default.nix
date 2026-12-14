{ core, platform }:
let
  inherit (builtins)
    attrNames
    attrValues
    concatMap
    elem
    filter
    ;
  required_channels = [
    "root"
    "bus"
    "authentication"
    "authorization"
    "unlocking"
    "name_service"
  ];
  start_keys = [
    "system.startup.bootloader"
    "flavors.(flavor).startup.kernel"
    "flavors.(flavor).startup.initramfs"
    "flavors.(flavor).startup.init"
  ];
  start_absence = node: !(elem node.key start_keys);
  node_adapters = node: attrValues (node.adapters or { });
  adapters = concatMap node_adapters (
    filter start_absence (attrValues platform.cymenixos.tree.nodes)
  );
  unrequired_channels =
    adapter:
    let
      unrequired_presence =
        channel:
        elem channel adapter.realizations
        && !(elem channel adapter.required_realizations);
    in
    filter unrequired_presence required_channels;
  unrequired_record = adapter: {
    inherit (adapter) name;
    channels = unrequired_channels adapter;
  };
  unrequired_presence = record: record.channels != [ ];
  inherit (core.module_system) filling type;
  inherit (platform.structures) channels;
  variant = stated_error: stated_error.variant;
in
[
  {
    name = "the interface linux names every channel of its realizations";
    outcome = attrNames channels;
    expectation = [
      "account_services"
      "applications"
      "audio"
      "authentication"
      "authorization"
      "boot"
      "boot_partitions"
      "bootloader"
      "bus"
      "desktop"
      "devices"
      "drivers"
      "early"
      "elevation"
      "emulation"
      "firewall"
      "home"
      "hypervisor"
      "initramfs"
      "kernel"
      "keyring"
      "locale"
      "logging"
      "login"
      "name_resolution"
      "name_service"
      "notifications"
      "persistence"
      "portals"
      "probes"
      "root"
      "sealed_keys"
      "secrets"
      "services"
      "shell"
      "shells"
      "tasks"
      "tokens"
      "unlocking"
      "userland"
    ];
  }
  {
    name =
      "every adapter outside the start of a minimal system that offers the root, the bus,"
      + " the authentication, the authorization, the unlocking or the cache of names requires"
      + " a reader of it";
    outcome = filter unrequired_presence (map unrequired_record adapters);
    expectation = [ ];
  }
  {
    name = "a home states no program, file or secret by default";
    outcome =
      (filling {
        type = channels.home;
        value = { };
      }).secrets;
    expectation = [ ];
  }
  {
    name = "the work of the bus states no session services by default";
    outcome =
      (filling {
        type = channels.bus;
        value = { };
      }).session;
    expectation.services = [ ];
  }
  {
    name = "a keyring offers the Secret Service as its protocol and refuses any other";
    outcome =
      map
        (
          protocol:
          map variant (
            type.errors {
              type = channels.keyring;
              value = { inherit protocol; };
            }
          )
        )
        [
          "secret_service"
          "gnome-libsecret"
        ];
    expectation = [
      [ ]
      [ "type_mismatch" ]
    ];
  }
  {
    name = "a hook of the hypervisor refuses a device that is no bus address";
    outcome = map variant (
      type.specification_errors {
        type = channels.hypervisor;
        value.hooks = [
          {
            name = "probe";
            devices = [ "gpu" ];
          }
        ];
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the sound server of Linux offers its socket by its protocol and its path";
    outcome = attrNames channels.audio.fields.socket.type.fields;
    expectation = [
      "path"
      "protocol"
    ];
  }
  {
    name = "a socket of a sound protocol that Linux does not serve is refused";
    outcome = map variant (
      type.errors {
        type = channels.audio;
        value.socket = {
          protocol = "jack";
          path = "jack/default";
        };
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a sound server of Linux serves no protocol to its clients by default";
    outcome =
      (filling {
        type = channels.audio;
        value.socket = {
          protocol = "pulseaudio";
          path = "pulse/native";
        };
      }).protocols;
    expectation = [ ];
  }
]
