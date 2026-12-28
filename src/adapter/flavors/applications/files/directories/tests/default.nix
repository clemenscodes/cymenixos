{ cymenixos }:
let
  inherit (cymenixos) filling type;
  inherit (builtins) attrNames;
  directories = import ../. { inherit cymenixos; };
  errors =
    structure_type: value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = structure_type;
        inherit value;
      }
    );
  settings = filling {
    type = directories.settings;
    value = { };
  };
  marker_name = marker: marker.name;
in
[
  {
    name = "the directories of a flavor are an option";
    outcome = directories.adapters.name;
    expectation = "optional";
  }
  {
    name = "a change of the directories needs an activation";
    outcome = directories.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the directories belong to an account";
    outcome = map marker_name directories.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the directories have no entry";
    outcome = directories.entry;
    expectation = null;
  }
  {
    name = "the locations name the nine directories of a desktop by default";
    outcome = attrNames settings.locations;
    expectation = [
      "desktop"
      "documents"
      "downloads"
      "games"
      "music"
      "pictures"
      "projects"
      "public_share"
      "videos"
    ];
  }
  {
    name = "the pictures retain the screenshots and wallpapers, and the adapter the rest";
    outcome = {
      inherit (settings.collections)
        screenshots
        wallpapers
        programs
        sources
        ;
    };
    expectation = {
      screenshots = "Pictures/screenshots";
      wallpapers = "Pictures/wallpaper";
      programs = null;
      sources = null;
    };
  }
  {
    name = "the directories write no content by default";
    outcome = settings.contents;
    expectation = [ ];
  }
  {
    name = "a path of a location is a text, never a number";
    outcome = errors directories.settings { locations.downloads = 7; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a content without its source misses a field";
    outcome = errors directories.settings {
      contents = [ { path = "Documents/notes"; } ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "the paths of the interface are a map of texts";
    outcome = errors directories.interface {
      paths.downloads = "Downloads";
    };
    expectation = [ ];
  }
  {
    name = "the interface of the directories without its paths misses a field";
    outcome = errors directories.interface { };
    expectation = [ "field_absence" ];
  }
  {
    name = "the directories read the collections of every package manager of the account";
    outcome =
      directories.dependencies.package_managers
      == type.map (type.adapter cymenixos.ports.flavors.applications.package_manager);
    expectation = true;
  }
]
