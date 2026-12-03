{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    filter
    head
    ;
  node_path = "flavors/network/names/resolution";
  openresolv = cymenixos.tree.nodes.${node_path}.adapters.openresolv;
  implementation =
    nameservers:
    openresolv.implementation {
      node = { inherit nameservers; };
      settings = { };
      dependencies = { };
      contributions = [ ];
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  receiver_name = contribution: concatStringsSep "." contribution.receiver.path;
  receiver_contribution =
    nameservers: receiver:
    let
      receiver_presence = contribution: receiver_name contribution == receiver;
    in
    (head (filter receiver_presence (implementation nameservers).contributions))
    .value;
  hierarchy =
    nameservers: receiver_contribution nameservers "flavors.base.hierarchy";
  transition_step = nameservers: head (hierarchy nameservers).steps.transition;
  argument_text = argument: argument.text;
  step_invocation = nameservers: (transition_step nameservers).invocation;
  step_arguments =
    nameservers:
    map argument_text (transition_step nameservers).invocation.arguments;
  step_program = nameservers: baseNameOf (step_invocation nameservers).program;
in
[
  {
    name = "an openresolv contributes to the hierarchy and to nothing else";
    outcome = map receiver_name (implementation [ ]).contributions;
    expectation = [ "flavors.base.hierarchy" ];
  }
  {
    name = "an openresolv hands its record program to the dependents";
    outcome = baseNameOf (implementation [ ]).interface.record_program;
    expectation = "resolvconf";
  }
  {
    name = "an openresolv installs the program and its configuration file";
    outcome = map (file: file.path) (hierarchy [ ]).configuration_files;
    expectation = [ "/etc/resolvconf.conf" ];
  }
  {
    name = "an openresolv registers its nameservers after the activation";
    outcome = {
      inherit (transition_step [ "1.1.1.1" ]) name predecessors;
      program = step_program [ "1.1.1.1" ];
    };
    expectation = {
      name = "machine_nameservers";
      predecessors = [ "activation" ];
      program = "register-nameservers";
    };
  }
  {
    name = "an openresolv without nameservers deletes the static record";
    outcome = {
      program = step_program [ ];
      arguments = step_arguments [ ];
    };
    expectation = {
      program = "resolvconf";
      arguments = [
        "-d"
        "static"
        "-f"
      ];
    };
  }
]
