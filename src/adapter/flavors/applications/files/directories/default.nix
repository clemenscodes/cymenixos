{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (cymenixos.linux.structures.generation) configuration_file;
  paths = type.map type.text;
  default_places = {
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
    programs = ".local/bin";
    sources = ".local/src";
  };
  collection = structure "directory collection" {
    name = field type.text { };
    path = field type.text { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  settings = structure "directories" {
    places = field paths { default = default_places; };
    collections = field paths { default = default_collections; };
    contents = list_field configuration_file;
  };
  reception.structure = structure "directories work" {
    collections = list_field collection;
  };
  interface = structure "directories interface" {
    paths = field paths { };
  };
}
