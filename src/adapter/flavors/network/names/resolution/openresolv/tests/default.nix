{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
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
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  root_work =
    nameservers: head (implementation nameservers).interface.realization.root;
  transition_invocation =
    nameservers: head (root_work nameservers).phases.transition;
  argument_text = argument: argument.text;
  invocation_arguments =
    nameservers: map argument_text (transition_invocation nameservers).arguments;
  invocation_program =
    nameservers: baseNameOf (transition_invocation nameservers).program;
in
[
  {
    name = "an openresolv offers its realization in the channels name_resolution and root";
    outcome = attrNames (implementation [ ]).interface.realization;
    expectation = [
      "name_resolution"
      "root"
    ];
  }
  {
    name = "an openresolv adds and removes a record through programs of its own";
    outcome = {
      addition = baseNameOf (implementation [ ]).interface.record.addition;
      removal = baseNameOf (implementation [ ]).interface.record.removal;
    };
    expectation = {
      addition = "resolution-record-addition";
      removal = "resolution-record-removal";
    };
  }
  {
    name = "an openresolv offers resolvconf to the tools that call it themselves";
    outcome =
      map (work: baseNameOf work.resolvconf_program)
        (implementation [ ]).interface.realization.name_resolution;
    expectation = [ "resolvconf" ];
  }
  {
    name = "an openresolv installs the program and its configuration file";
    outcome = map (file: file.path) (root_work [ ]).configuration_files;
    expectation = [ "/etc/resolvconf.conf" ];
  }
  {
    name = "an openresolv registers its nameservers in the transition";
    outcome = invocation_program [ "1.1.1.1" ];
    expectation = "register-nameservers";
  }
  {
    name = "an openresolv without nameservers deletes the static record";
    outcome = {
      program = invocation_program [ ];
      arguments = invocation_arguments [ ];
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
