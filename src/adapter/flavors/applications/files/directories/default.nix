{ core, platform, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (platform.structures.generation) configuration_file;
  paths = type.map type.text;
  default_places = {
    desktop = "Desktop";
    documents = "Documents";
    downloads = "Downloads";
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
    programs = ".local/bin";
  };
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  settings = structure "directories" {
    places = field paths { default = default_places; };
    collections = field paths { default = default_collections; };
    contents = list_field configuration_file;
  };
  interface = structure "directories interface" {
    paths = field paths { };
  };
}
