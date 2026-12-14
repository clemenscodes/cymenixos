{ cymenixos, ... }:
let
  inherit (builtins) attrNames head;
  inherit (cymenixos.packages) stevenblack-blocklist;
  node_path = "flavors/network/names/block_lists";
  stevenblack = cymenixos.tree.nodes.${node_path}.adapters.stevenblack;
  implementation =
    categories:
    stevenblack.implementation {
      node = { inherit categories; };
      settings = { };
      dependencies = { };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  channel_names =
    categories: attrNames (implementation categories).interface.realization;
  host_tables =
    categories:
    (head (implementation categories).interface.realization.root).host_names.tables;
in
[
  {
    name = "a stevenblack offers its realization in the channel root and nothing else";
    outcome = channel_names [ "advertising" ];
    expectation = [ "root" ];
  }
  {
    name = "a stevenblack of advertising offers the root the unified list";
    outcome = host_tables [ "advertising" ];
    expectation = [ "${stevenblack-blocklist.ads}/hosts" ];
  }
  {
    name = "a stevenblack offers the root every category in its order";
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
    name = "a stevenblack without a category offers the root no table";
    outcome = host_tables [ ];
    expectation = [ ];
  }
  {
    name = "a stevenblack declares no settings of its own";
    outcome = stevenblack.settings.fields;
    expectation = { };
  }
]
