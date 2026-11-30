{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) readFile;
  inherit (packages)
    coreutils
    sunshine
    util-linux
    writeTextFile
    ;
  inherit (core.module_system) adapter contribution;
  inherit (core) permission process;
  inherit (permission) resources;
  need =
    resource: action: mechanisms:
    permission.need {
      principal = permission.principal.service_identity "sunshine";
      inherit resource mechanisms;
      actions = [ action ];
    };
  needs = [
    (need resources.graphics "capture" [
      "capability"
      "group"
    ])
    (need resources.input_devices "read" [
      "group"
      "device_rule"
    ])
    (need resources.uinput "create" [
      "group"
      "device_rule"
    ])
    (need resources.network "listen" [ "firewall_opening" ])
  ];
  state_directory = "/var/lib/sunshine";
  capability = "+sys_admin";
  daemon_arguments = [
    "--reuid=sunshine"
    "--regid=sunshine"
    "--init-groups"
    "--bounding-set=-all,${capability}"
    "--inh-caps=${capability}"
    "--ambient-caps=${capability}"
    "--"
    "${sunshine}/bin/sunshine"
  ];
  setpriv_program = "${util-linux}/bin/setpriv";
  daemon_invocation = process.invocation setpriv_program daemon_arguments // {
    environment.HOME = state_directory;
  };
  state_arguments = [
    "--directory"
    "--owner=sunshine"
    "--group=sunshine"
    "--mode=0700"
    state_directory
  ];
  install_program = "${coreutils}/bin/install";
  state_invocation = process.invocation install_program state_arguments;
  state_step = process.step "remote_desktop_state" state_invocation {
    predecessors = [ "activation" ];
  };
  listening_ports = {
    transmission_control_protocol = [
      47984
      47989
      47990
      48010
    ];
    user_datagram_protocol = [
      47998
      47999
      48000
      48002
      48010
    ];
  };
  opening = protocol: port: { inherit protocol port; };
  openings =
    map (opening "transmission_control_protocol") listening_ports.transmission_control_protocol
    ++ map (opening "user_datagram_protocol") listening_ports.user_datagram_protocol;
  device_rules = writeTextFile {
    name = "sunshine-udev-rules";
    destination = "/lib/udev/rules.d/60-sunshine.rules";
    text = readFile ./foreign_code/sunshine.rules;
  };
in
adapter {
  port = ports.flavors.network.remote.desktop;
  name = "sunshine";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.security.authorization
    ports.flavors.network.protection.firewall
    ports.flavors.hardware.devices
    ports.flavors.startup.initramfs
    ports.flavors.base.hierarchy
  ];
  implementation = _: {
    contributions = [
      (contribution ports.flavors.startup.init {
        services = [
          {
            name = "sunshine";
            log.name = "sunshine";
            invocation = daemon_invocation;
          }
        ];
      })
      (contribution ports.flavors.security.authorization { inherit needs; })
      (contribution ports.flavors.network.protection.firewall {
        inherit openings;
      })
      (contribution ports.flavors.hardware.devices {
        rules.derivations = [ device_rules ];
      })
      (contribution ports.flavors.startup.initramfs {
        modules.start = [
          "uinput"
          "uhid"
        ];
      })
      (contribution ports.flavors.base.hierarchy {
        groups = [ "uinput" ];
        service_accounts = [
          {
            name = "sunshine";
            home = state_directory;
            groups = [
              "input"
              "uinput"
              "render"
              "video"
            ];
          }
        ];
        steps.transition = [ state_step ];
      })
    ];
  };
}
