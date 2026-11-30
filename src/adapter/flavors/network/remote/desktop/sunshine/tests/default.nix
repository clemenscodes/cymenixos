{
  core,
  packages,
  platform,
}:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    filter
    head
    isString
    match
    readFile
    split
    ;
  inherit (core) permission;
  rule_lines = split "\n" (readFile ../foreign_code/sunshine.rules);
  session_uinput_line =
    line: isString line && match ".*uinput.*uaccess.*" line != null;
  session_uinput_lines = filter session_uinput_line rule_lines;
  node_path = "flavors/network/remote/desktop";
  sunshine = platform.tree.nodes.${node_path}.adapters.sunshine;
  implementation = sunshine.implementation {
    node = { };
    settings = { };
    dependencies = { };
    contributions = [ ];
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  receiver_name = contribution: concatStringsSep "." contribution.receiver.path;
  contribution_value =
    receiver:
    let
      receiver_presence = contribution: receiver_name contribution == receiver;
    in
    (head (filter receiver_presence implementation.contributions)).value;
  hierarchy = contribution_value "flavors.base.hierarchy";
  firewall_work = contribution_value "flavors.network.protection.firewall";
  service = head (contribution_value "flavors.startup.init").services;
  inherit (contribution_value "flavors.security.authorization") needs;
  step = head hierarchy.steps.transition;
  argument_text = argument: argument.text;
  need_summary = need: {
    service_identity = need.principal.name;
    inherit (need) actions mechanisms;
    kind_name = need.resource.kind.name;
    inherit (need.resource.kind) escalations;
  };
  need_errors =
    authorization: permission.need.errors { inherit authorization needs; };
  acknowledged_authorization.service_identities.sunshine.acknowledgement =
    permission.acknowledgement.machine_authority;
  fixture = import ../../../../../tests/fixture { inherit core platform; };
  remote_desktop.remote.desktop.adapter = "sunshine";
  machine_errors =
    security:
    (fixture.machine {
      flavor = {
        network = remote_desktop;
        services.message_bus.adapter = "dbus";
        inherit security;
      };
    }).errors;
  absence = kind_name: action_name: {
    variant = "acknowledgement_absence";
    path = [
      "service_identities"
      "sunshine"
      "acknowledgement"
    ];
    inherit kind_name action_name;
  };
in
[
  {
    name = "a sunshine declares no settings of its own";
    outcome = sunshine.settings.fields;
    expectation = { };
  }
  {
    name = "a sunshine yields no error of its own";
    outcome = implementation.errors or [ ];
    expectation = [ ];
  }
  {
    name = "a sunshine contributes to six receivers";
    outcome = map receiver_name implementation.contributions;
    expectation = [
      "flavors.startup.init"
      "flavors.security.authorization"
      "flavors.network.protection.firewall"
      "flavors.hardware.devices"
      "flavors.startup.initramfs"
      "flavors.base.hierarchy"
    ];
  }
  {
    name = "a sunshine needs the capture, the input devices and its ports";
    outcome = map need_summary needs;
    expectation = [
      {
        service_identity = "sunshine";
        kind_name = "graphics";
        actions = [ "capture" ];
        escalations = [ "capture" ];
        mechanisms = [
          "capability"
          "group"
        ];
      }
      {
        service_identity = "sunshine";
        kind_name = "input_devices";
        actions = [ "read" ];
        escalations = [ "read" ];
        mechanisms = [
          "group"
          "device_rule"
        ];
      }
      {
        service_identity = "sunshine";
        kind_name = "uinput";
        actions = [ "create" ];
        escalations = [ "create" ];
        mechanisms = [
          "group"
          "device_rule"
        ];
      }
      {
        service_identity = "sunshine";
        kind_name = "network";
        actions = [ "listen" ];
        escalations = [ ];
        mechanisms = [ "firewall_opening" ];
      }
    ];
  }
  {
    name = "an authorization without acknowledgement refuses every escalation";
    outcome = need_errors { };
    expectation = [
      (absence "graphics" "capture")
      (absence "input_devices" "read")
      (absence "uinput" "create")
    ];
  }
  {
    name = "an authorization that acknowledges sunshine accepts its needs";
    outcome = need_errors acknowledged_authorization;
    expectation = [ ];
  }
  {
    name = "an absent acknowledgement of sunshine has the text of the rule";
    outcome = core.error.description (head (need_errors { }));
    expectation =
      "service_identities.sunshine.acknowledgement: "
      + "the action capture of the resource kind graphics "
      + "equals the authority of the machine, "
      + "and the grant states no acknowledgement of it";
  }
  {
    name = "a machine with sunshine and no authorization is a delivery absence";
    outcome = machine_errors { };
    expectation = [
      {
        variant = "delivery_absence";
        path = [
          "flavors"
          "console"
          "network"
          "remote"
          "desktop"
          "contributions"
          1
        ];
        key = "flavors.(flavor).security.authorization";
      }
    ];
  }
  {
    name = "a machine whose authorization acknowledges sunshine has no error";
    outcome = machine_errors {
      authorization = {
        adapter = "polkit";
        inherit (acknowledged_authorization) service_identities;
      };
    };
    expectation = [ ];
  }
  {
    name = "a sunshine runs as its account with the capture capability alone";
    outcome = {
      inherit (service) name;
      program = baseNameOf service.invocation.program;
      arguments = map argument_text service.invocation.arguments;
      inherit (service.invocation) environment;
    };
    expectation = {
      name = "sunshine";
      program = "setpriv";
      arguments = [
        "--reuid=sunshine"
        "--regid=sunshine"
        "--init-groups"
        "--bounding-set=-all,+sys_admin"
        "--inh-caps=+sys_admin"
        "--ambient-caps=+sys_admin"
        "--"
        "${packages.sunshine}/bin/sunshine"
      ];
      environment.HOME = "/var/lib/sunshine";
    };
  }
  {
    name = "a sunshine opens its ports of TCP and UDP in the firewall";
    outcome = firewall_work.openings;
    expectation = [
      {
        protocol = "transmission_control_protocol";
        port = 47984;
      }
      {
        protocol = "transmission_control_protocol";
        port = 47989;
      }
      {
        protocol = "transmission_control_protocol";
        port = 47990;
      }
      {
        protocol = "transmission_control_protocol";
        port = 48010;
      }
      {
        protocol = "user_datagram_protocol";
        port = 47998;
      }
      {
        protocol = "user_datagram_protocol";
        port = 47999;
      }
      {
        protocol = "user_datagram_protocol";
        port = 48000;
      }
      {
        protocol = "user_datagram_protocol";
        port = 48002;
      }
      {
        protocol = "user_datagram_protocol";
        port = 48010;
      }
    ];
  }
  {
    name = "a sunshine hands the device manager its rules of uinput and uhid";
    outcome = map (
      derivation: derivation.name
    ) (contribution_value "flavors.hardware.devices").rules.derivations;
    expectation = [ "sunshine-udev-rules" ];
  }
  {
    name = "a sunshine loads the modules of uinput and uhid at the start";
    outcome = (contribution_value "flavors.startup.initramfs").modules.start;
    expectation = [
      "uinput"
      "uhid"
    ];
  }
  {
    name = "a sunshine keeps its account in the groups of input and graphics";
    outcome = hierarchy.service_accounts;
    expectation = [
      {
        name = "sunshine";
        home = "/var/lib/sunshine";
        groups = [
          "input"
          "uinput"
          "render"
          "video"
        ];
      }
    ];
  }
  {
    name = "a sunshine gives uinput to its group alone and to no session";
    outcome = session_uinput_lines;
    expectation = [ ];
  }
  {
    name = "a sunshine creates its home after the activation";
    outcome = {
      inherit (step) name predecessors;
      program = baseNameOf step.invocation.program;
      arguments = map argument_text step.invocation.arguments;
    };
    expectation = {
      name = "remote_desktop_state";
      predecessors = [ "activation" ];
      program = "install";
      arguments = [
        "--directory"
        "--owner=sunshine"
        "--group=sunshine"
        "--mode=0700"
        "/var/lib/sunshine"
      ];
    };
  }
]
