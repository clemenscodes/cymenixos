{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep head;
  inherit (cymenixos.packages) stevenblack-blocklist;
  node_path = "flavors/network/names/block_lists";
  stevenblack = cymenixos.tree.nodes.${node_path}.adapters.stevenblack;
  implementation =
    categories:
    stevenblack.implementation {
      node = { inherit categories; };
      settings = { };
      dependencies = { };
      contributions = [ ];
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  receiver_name = contribution: concatStringsSep "." contribution.receiver.path;
  receiver_names =
    categories: map receiver_name (implementation categories).contributions;
  host_tables =
    categories:
    (head (implementation categories).contributions).value.host_names.tables;
in
[
  {
    name = "a stevenblack contributes to the hierarchy and to nothing else";
    outcome = receiver_names [ "advertising" ];
    expectation = [ "flavors.base.hierarchy" ];
  }
  {
    name = "a stevenblack of advertising hands the hierarchy the unified list";
    outcome = host_tables [ "advertising" ];
    expectation = [ "${stevenblack-blocklist.ads}/hosts" ];
  }
  {
    name = "a stevenblack hands the hierarchy every category in its order";
    outcome = host_tables [
      "advertising"
      "fake_news"
      "gambling"
      "pornography"
      "social_media"
    ];
    expectation = [
      "${stevenblack-blocklist.ads}/hosts"
      "${stevenblack-blocklist.fakenews}/hosts"
      "${stevenblack-blocklist.gambling}/hosts"
      "${stevenblack-blocklist.porn}/hosts"
      "${stevenblack-blocklist.social}/hosts"
    ];
  }
  {
    name = "a stevenblack of an extension alone leaves out the unified list";
    outcome = host_tables [ "gambling" ];
    expectation = [ "${stevenblack-blocklist.gambling}/hosts" ];
  }
  {
    name = "a stevenblack without a category hands the hierarchy no table";
    outcome = host_tables [ ];
    expectation = [ ];
  }
  {
    name = "a stevenblack declares no settings of its own";
    outcome = stevenblack.settings.fields;
    expectation = { };
  }
]
