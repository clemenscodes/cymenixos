{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (cymenixos.ports.flavors.applications) package_manager;
  inherit (structure) field list_field;
  inherit (cymenixos.generation.structures) configuration_file;
  paths = type.map type.text;
  collection_paths = type.map (type.option type.text);
  default_locations = {
    desktop = "Desktop";
    documents = "Documents";
    downloads = "Downloads";
    games = "Games";
    music = "Music";
    pictures = "Pictures";
    projects = "Projects";
    public_share = "Public";
    videos = "Videos";
  };
  default_collections = {
    screenshots = "Pictures/screenshots";
    wallpapers = "Pictures/wallpaper";
    vector_graphics = "Pictures/svg";
    disk_images = "Public/isos";
    notes = "Documents/notes";
    programs = null;
    sources = null;
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies.package_managers = type.map (type.adapter package_manager);
  settings = structure "directories" {
    locations = field paths { default = default_locations; };
    collections = field collection_paths { default = default_collections; };
    contents = list_field configuration_file;
  };
  interface = structure "directories interface" {
    paths = field paths { };
  };
}
