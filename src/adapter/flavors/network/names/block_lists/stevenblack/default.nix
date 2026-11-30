{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) stevenblack-blocklist;
  inherit (core.module_system) adapter contribution;
  category_lists = {
    advertising = stevenblack-blocklist.ads;
    fake_news = stevenblack-blocklist.fakenews;
    inherit (stevenblack-blocklist) gambling;
    pornography = stevenblack-blocklist.porn;
    social_media = stevenblack-blocklist.social;
  };
  host_table = category: "${category_lists.${category}}/hosts";
in
adapter {
  port = ports.flavors.network.names.block_lists;
  name = "stevenblack";
  receivers = [ ports.flavors.base.hierarchy ];
  implementation =
    { node, ... }:
    {
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          host_names.tables = map host_table node.categories;
        })
      ];
    };
}
