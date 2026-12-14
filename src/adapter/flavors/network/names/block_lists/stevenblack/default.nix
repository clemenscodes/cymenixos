{ cymenixos, ... }:
let
  inherit (cymenixos) adapter ports;
  inherit (cymenixos.packages) stevenblack-blocklist;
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
  kernel_interfaces = [ "linux" ];
  realizations = [ "root" ];
  required_realizations = [ "root" ];
  implementation =
    { node, ... }:
    {
      interface.realization = {
        root = [
          {
            host_names.tables = map host_table node.categories;
          }
        ];
      };
    };
}
