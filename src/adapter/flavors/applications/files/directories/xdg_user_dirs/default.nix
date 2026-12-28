{ cymenixos, ... }:
let
  inherit (cymenixos)
    account_home
    adapter
    packages
    ports
    ;
  inherit (builtins)
    attrNames
    attrValues
    concatMap
    elem
    filter
    hasAttr
    head
    listToAttrs
    ;
  inherit (packages) lib writeText xdg-user-dirs;
  inherit (lib) concatMapStrings toUpper unique;
  directory_variables = {
    desktop = [ "XDG_DESKTOP_DIR" ];
    documents = [ "XDG_DOCUMENTS_DIR" ];
    downloads = [ "XDG_DOWNLOAD_DIR" ];
    music = [ "XDG_MUSIC_DIR" ];
    pictures = [ "XDG_PICTURES_DIR" ];
    projects = [ "XDG_PROJECTS_DIR" ];
    public_share = [
      "XDG_PUBLICSHARE_DIR"
      "XDG_PUBLIC_DIR"
    ];
    templates = [ "XDG_TEMPLATES_DIR" ];
    videos = [ "XDG_VIDEOS_DIR" ];
    screenshots = [ "XDG_SCREENSHOT_DIR" ];
    wallpapers = [ "XDG_WALLPAPER_DIR" ];
    vector_graphics = [ "XDG_SVG_DIR" ];
    disk_images = [ "XDG_ISO_DIR" ];
    notes = [ "XDG_NOTE_DIR" ];
    programs = [ "XDG_BIN_HOME" ];
  };
  base_collections = {
    programs = ".local/bin";
    sources = ".local/src";
  };
  base_directories = {
    XDG_CACHE_HOME = ".cache";
    XDG_CONFIG_HOME = ".config";
    XDG_DATA_HOME = ".local/share";
    XDG_STATE_HOME = ".local/state";
  };
  variable_names =
    directory_name:
    directory_variables.${directory_name}
      or [ "XDG_${toUpper directory_name}_DIR" ];
  user_directory_configuration = writeText "user-dirs.conf" "enabled=False\n";
  content_path = content: content.path;
  home_directory = path: { inherit path; };
  session_variable = home: name: path: {
    inherit name;
    value = "${home}/${path}";
  };
  base_variable =
    home: name:
    let
      path = base_directories.${name};
    in
    session_variable home name path;
  base_variables = home: map (base_variable home) (attrNames base_directories);
  base_collection_entries =
    stated_collections:
    let
      collection_path =
        name:
        if stated_collections.${name} == null then
          base_collections.${name}
        else
          stated_collections.${name};
      path_presence =
        name: stated_collections.${name} != null || hasAttr name base_collections;
      entry = name: {
        inherit name;
        value = collection_path name;
      };
    in
    listToAttrs (map entry (filter path_presence (attrNames stated_collections)));
  collection_entry = collection: {
    inherit (collection) name;
    value = collection.path;
  };
in
adapter {
  port = ports.flavors.applications.files.directories;
  name = "xdg_user_dirs";
  realizations = [ "home" ];
  kernel_interfaces = [ "linux" ];
  implementation =
    {
      node,
      entries,
      dependencies,
      ...
    }:
    let
      inherit (node) locations contents;
      collections = base_collection_entries node.collections;
      home = account_home entries.user;
      paths = locations // collections;
      manager_collections = manager: manager.collections;
      offered_collections = concatMap manager_collections (
        attrValues dependencies.package_managers
      );
      offered_paths = listToAttrs (map collection_entry offered_collections);
      interface_paths = offered_paths // paths;
      content_paths = map content_path contents;
      location_line =
        location_name:
        let
          path = locations.${location_name};
          variable_name = head (variable_names location_name);
        in
        "${variable_name}=\"$HOME/${path}\"\n";
      location_names = attrNames locations;
      user_directory_file = writeText "user-dirs.dirs" (
        concatMapStrings location_line location_names
      );
      content_absence = path: !(elem path content_paths);
      created_paths = filter content_absence (unique (attrValues paths));
      path_variables =
        directory_name:
        let
          path = paths.${directory_name};
          variable = name: session_variable home name path;
        in
        map variable (variable_names directory_name);
      directory_session_variables = concatMap path_variables (attrNames paths);
      variables = directory_session_variables ++ base_variables home;
    in
    {
      interface.paths = interface_paths;
      interface.realization = {
        home = [
          {
            programs = [ xdg-user-dirs ];
            files = [
              {
                path = ".config/user-dirs.dirs";
                source = "${user_directory_file}";
              }
              {
                path = ".config/user-dirs.conf";
                source = "${user_directory_configuration}";
              }
            ]
            ++ contents;
            directories = map home_directory created_paths;
            session = { inherit variables; };
            persistence.directories = attrValues locations;
          }
        ];
      };
    };
}
